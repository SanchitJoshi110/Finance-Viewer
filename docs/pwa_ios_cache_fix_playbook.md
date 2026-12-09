# Playbook: iOS "Add to Home Screen" PWA not fetching new deployments

Reusable reference for any web app (Flutter web or otherwise) that will be
used on iOS as an "Add to Home Screen" standalone PWA. Apply this from the
start of a new project rather than discovering the problem in production.

## The problem

An iOS "Add to Home Screen" PWA does not reliably fetch a new deployment on
the next cold start. Symptoms:

- After deploying new files to the server, reopening the home-screen icon
  (even force-closing and reopening several times in a row) keeps showing
  the old version.
- A small, separately-fetched file (e.g. a version marker fetched via
  `fetch()`) updates fine, while the main JS bundle (loaded via
  `<script src="...">` during page bootstrap) stays stale — this is the
  clearest sign of this exact bug, not a generic caching issue.
- No fixed number of cold starts predicts when it refreshes, but leaving
  the device untouched for a while (roughly an hour or more) makes it
  self-correct next time it's opened.

**Root cause**: iOS frequently does not terminate a backgrounded standalone
PWA's WebView when the app is "closed." Instead it freezes/suspends the page
in memory and later resumes that same frozen page when the icon is tapped
again. A resume like this makes **no network request at all**, so no
`Cache-Control` header, however strict, can have any effect — the browser
never asks the server anything. Ordinary HTTP caching (browser heuristics,
a CDN/proxy) is a secondary, smaller contributor; the WebKit freeze/resume
behavior is the dominant cause of the "unpredictable, wall-clock-driven"
pattern.

## The solution (two independent layers)

Both layers are required. Layer 1 handles genuine fresh loads (new device,
process actually killed by iOS, first install). Layer 2 handles the
freeze/resume case, which layer 1 structurally cannot reach.

### Layer 1 — Server: forbid caching of the entry files

Set `Cache-Control: no-store` (not just `no-cache`) on the small set of
files whose freshness actually matters for "did my new code deploy":
the entry HTML document, the JS bootstrap/loader script, the main JS
bundle, and any small version/manifest file the app reads at runtime.
Do **not** apply this to fonts/images/large asset caches (canvaskit, etc.)
— those are fine to cache normally and doing so keeps load times reasonable.

For Apache (e.g. GoDaddy shared hosting), in `.htaccess` at the web root:

```apache
<IfModule mod_headers.c>
  <FilesMatch "^(index\.html|flutter_bootstrap\.js|main\.dart\.js|version\.json|manifest\.json)$">
    Header set Cache-Control "no-store, no-cache, must-revalidate, max-age=0"
    Header set Pragma "no-cache"
    Header set Expires "0"
  </FilesMatch>
</IfModule>
```

Adjust the filename list to whatever the framework's build actually
produces (e.g. a bundler's main entry chunk). For a non-Apache host, set
the equivalent response headers (`Cache-Control: no-store`, `Pragma:
no-cache`, `Expires: 0`) on those same files.

Verify this is actually taking effect after deploying, with:

```
curl -sI https://yourapp.example.com/path/index.html
```

and confirm `Cache-Control: no-store` is present in the response. Don't
assume the header module is enabled — check it directly.

### Layer 2 — Client: detect a resumed frozen page and force a real reload

Add an inline script in the entry HTML document, running before the main
app script loads, that:

1. Fetches a small version/marker file (the same one layer 1 covers, e.g.
   `version.json`) with `{ cache: 'no-store' }` — this bypasses any HTTP
   cache at the JS level regardless of what the browser would otherwise do.
2. Compares the fetched content to the last value seen **this session**
   (stored in `sessionStorage`, not `localStorage` — session storage is
   scoped to the page's process lifetime, so it resets on a genuine cold
   start but survives a plain background/foreground resume, which is
   exactly the distinction needed).
3. On the first check (no stored value yet), just stores it — no reload.
4. On a mismatch, forces a real navigation to a URL a cache cannot already
   have an entry for (append a fresh timestamp query parameter), which
   guarantees a real network fetch regardless of any cache's header
   compliance.
5. Registers this check on the `pageshow` event, not just on initial page
   load. `pageshow` is the one event WebKit fires both for a genuine load
   and for **resuming a frozen/suspended page** (`event.persisted` is
   `true` in that case) — it fires on an already-registered listener even
   though no script re-execution happens, because the frozen page
   (listeners included) is what's being unfrozen. This is the hook that
   actually sees the freeze/resume case that layer 1 cannot reach.

```html
<script>
  (function () {
    var LAST_SEEN_VERSION_KEY = '__lastSeenDeployVersionJson__';

    function checkForNewDeployment() {
      fetch('version.json', { cache: 'no-store' })
        .then(function (response) { return response.text(); })
        .then(function (body) {
          var lastSeen = sessionStorage.getItem(LAST_SEEN_VERSION_KEY);
          if (lastSeen === null) {
            sessionStorage.setItem(LAST_SEEN_VERSION_KEY, body);
            return;
          }
          if (lastSeen !== body) {
            var url = new URL(window.location.href);
            url.searchParams.set('_cb', Date.now().toString());
            window.location.replace(url.toString());
          }
        })
        .catch(function () {});
    }

    window.addEventListener('pageshow', checkForNewDeployment);
    checkForNewDeployment();
  })();
</script>
```

Place this script early in `<body>` (or `<head>`), before the tag that
loads the main app bundle, so it runs before/independent of the app itself.
It needs some file to act as the version marker — reuse whatever
build/version file the project already produces (a version.json, a build
manifest, etc.); it doesn't need to be created just for this.

### Don't reintroduce a caching service worker

If the project uses a service worker for offline support, do not give it
an offline-first or cache-first strategy for the entry HTML/JS on iOS.
iOS/WebKit has a known reliability bug where a service-worker-controlled
page's `fetch()` calls can hang indefinitely instead of failing or
completing, which shows up as a blank page or infinite spinner after a
deploy — much worse than staleness. If offline support is a real
requirement, network-first with a short timeout and explicit `skipWaiting`
+ `clients.claim()` on activate is the safer shape, but treat this as a
separate, carefully-tested decision — it is not needed for freshness itself
(layers 1 and 2 above solve freshness without any service worker).

## Implementation checklist for a new project

1. Identify the entry HTML file, the main JS bundle/bootstrap file(s), and
   whichever small file already carries a build/version marker.
2. Add the `Cache-Control: no-store` (+ `Pragma`/`Expires`) rule for exactly
   those files on the hosting server (layer 1).
3. Add the `pageshow` version-diff-and-reload script to the entry HTML,
   pointed at the version marker file, placed before the main app script
   loads (layer 2).
4. Deploy once. This first deploy only "primes" the mechanism — the
   currently-installed page on any device doesn't have the new script yet,
   so this deploy alone may still need a couple of cold starts before it's
   picked up. That's expected, not a bug.
5. From the next deploy onward, verify: make a small visible change, deploy
   it (no need to bump a version number — the marker-file diff is what
   drives the reload, not a version number by itself), then force-close and
   reopen the home-screen app several times in a row immediately. It should
   show the change on the very first reopen, every time.
6. Also test resuming from a plain background (not force-closed) — this is
   not expected to force a refresh unless iOS actually froze/evicted the
   page in that window, which is normal and not a failure of this fix.

## Testing protocol before trusting the fix on a new project

Don't declare this fixed from a single successful test — this class of bug
can appear to "self-heal" after an unpredictable delay, which is easily
mistaken for a working fix.

1. Deploy a small, easily visible change (no version bump needed).
2. Force-close and reopen the app 5-6 times back-to-back, immediately.
   Confirm the change shows on every single reopen, not just once.
3. Repeat with 2-3 more separate deploys over the following hours/days of
   normal use, not all in one sitting.
4. As a control, open the same URL in a normal browser tab (not the
   home-screen icon) right after deploying — it should always be fresh
   immediately. If it isn't, the problem is broader than iOS-standalone-
   specific and layer 1 (server headers) needs rechecking first.
