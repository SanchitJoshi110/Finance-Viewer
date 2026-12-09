# Problem brief: iOS home-screen PWA doesn't reliably fetch new deployments

## App/deployment context

- **Project**: MultiProViewer, a Flutter app (Android/iOS/Windows/web), repo root `e:\flutter_projects\MultiProViewer`.
- **Web build command** (current, in active use):
  ```
  flutter build web --release --base-href /multiproviewer/ --no-tree-shake-icons --pwa-strategy=none
  ```
- **Hosting**: GoDaddy shared hosting (Apache). The web build output (`build/web`) is manually uploaded (via cPanel File Manager, replacing all files) into a folder served at `http://www.multiprosoftware.in/multiproviewer/`.
- **How customers use it on iOS**: they open that URL in Safari, then "Add to Home Screen." From then on they launch it as a standalone PWA icon, not a normal Safari tab.
- **No SSL/HTTPS** — the whole app deliberately runs over plain HTTP (business/cost constraint, already accepted, not in scope to change).
- This is a business-critical customer-facing app (an accounting/statement-viewer tool), so customers must see the latest deployed version promptly and reliably — stale code has already caused real confusion (e.g. showing an old blank/broken screen, or missing new features customers were told about).

## The problem, precisely

After uploading a new `build/web` to the server (fully replacing old files), the **iOS "Add to Home Screen" PWA** does not reliably fetch the new deployment on the next cold start(s). Observed pattern from the most recent incident:

- Deployed an update to `api_sqlserver/companies.php` (server-side) + a corresponding Flutter client change (a new `station` field shown in the UI, requiring new client-side Dart/JS code, not just a server response change).
- Cold-started the iOS home-screen app **5-6 times** immediately after deployment — the new UI change (station subtext) did NOT appear each time.
- The user then left the device alone for **~2 hours**, came back, opened the app again, and **only then** did it show the new version.
- This is not a one-off: an earlier incident (before some of the fixes below) had the app stuck showing a **blank white page indefinitely** after a deploy, needing several redeploys before it self-recovered (never fully diagnosed why it eventually worked — see "Things already tried" below).

This means: whatever caching layer is responsible, it is not deterministic from the client side — number of cold starts doesn't predict when the refresh happens, but elapsed wall-clock time seems to (informally observed: ~2 hours idle appears to trigger it). This smells like standard HTTP heuristic cache freshness/expiry behavior in Safari/WebKit, but that's a hypothesis, not confirmed.

## Goal

**Every new deployment must be fetched and take effect on the very next cold start of the iOS home-screen PWA — deterministically, not "eventually."** No multi-hour wait, no "try closing and reopening a few times and hope." This is the single success criterion.

Secondary constraint: whatever the fix is, it must not require the customer to do anything manual (no "go clear Safari website data," no re-adding the home screen icon) for *future* updates — the whole point of this being a PWA instead of a native-store app is fast, invisible updates. A one-time remediation for currently-affected installs is acceptable if unavoidable, but the ongoing steady-state must be automatic.

## Things already tried, in chronological order, with outcomes

1. **Removed the Flutter-generated service worker entirely**, via `--pwa-strategy=none` on the build command. Before this, Flutter's default `flutter_service_worker.js` used an offline-first caching strategy, and on iOS specifically there's a known WebKit reliability bug where a service-worker-controlled page's `fetch()` calls can hang forever instead of failing/completing — this was the root cause of an earlier "blank page forever" and "buffering forever on a specific screen" incident. Removing the service worker did fix those specific hang bugs. **But it did not fix general staleness** — the app now does plain network fetches with no service worker involved, and it *still* sometimes serves old content for hours after a deploy.

2. **Added a one-time cleanup `<script>` in `web/index.html`** that runs on every page load: unregisters any leftover service worker registrations (`navigator.serviceWorker.getRegistrations().then(rs => rs.forEach(r => r.unregister()))`) and clears the Cache Storage API (`caches.keys().then(keys => keys.forEach(k => caches.delete(k)))`). This was meant to clean up service workers registered by *older* deploys (before `--pwa-strategy=none` was adopted), since simply not registering a new one doesn't remove an old one already active on a device. This appeared to eventually help the "blank page" incident self-resolve (unclear if it was this script succeeding on a delayed retry, or something else — WebKit's service-worker fetch bug meant even this cleanup script's own execution could theoretically be delayed/blocked).

3. **Added an `.htaccess` file** (Apache, since GoDaddy hosting is Apache) in `web/.htaccess` (so it's included in every `flutter build web` output automatically), setting explicit no-cache headers on the files most relevant to app freshness:
   ```apache
   <IfModule mod_headers.c>
     <FilesMatch "^(index\.html|flutter_bootstrap\.js|main\.dart\.js|version\.json)$">
       Header set Cache-Control "no-cache, must-revalidate"
     </FilesMatch>
   </IfModule>
   ```
   This is the most recent change and **has not yet been validated** against the exact failure mode described above (the `station` field deploy was made and tested *before* this `.htaccess` was added). It's a reasonable, standard fix for ordinary HTTP caching staleness, but:
   - It assumes GoDaddy's Apache actually has `mod_headers` enabled (not yet confirmed).
   - It assumes the *problem* is ordinary HTTP caching (browser or any intermediate CDN/proxy GoDaddy might have in front of shared hosting) rather than something iOS/WebKit-specific about how a standalone home-screen PWA's networking stack behaves differently from a normal Safari tab (which is the pattern from the original `--pwa-strategy=none` fix — WebKit treats standalone PWAs differently and has bugs there other browsers don't).
   - It's untested against the ~2-hour-delay phenomenon specifically — if that delay is caused by something OS-level (e.g. iOS suspending/throttling background network activity or DNS/cache behavior for backgrounded "app" processes, distinct from a normal Safari tab's lifecycle), a plain `Cache-Control` header on the HTTP response may not touch it at all.

4. **A version-check diagnostic tool** (not a fix, but the primary way this problem is even detected): the app has a "Version Info" screen (tap the MultiPro logo on the Company Selection screen) showing `PackageInfo.fromPlatform()`'s version/build number, which is bumped in `pubspec.yaml` before each deploy specifically so staleness can be confirmed/denied by eye. This is how the ~2-hour delay was actually observed and measured. Keep this tool intact — it's load-bearing for diagnosing whatever fix is attempted next.

## What is NOT the cause (ruled out)

- Not a server-side deployment mistake — the correct new files were confirmed uploaded and replacing the old ones each time (verified via direct API responses / raw JSON checks in earlier incidents in this same project).
- Not (at least not solely) the Flutter service worker — it's fully disabled (`--pwa-strategy=none`) and the problem persists.
- Not simply "forgot to bump pubspec version" — this has been tested both with and without a version bump; the staleness is about the underlying JS/HTML fetch, not about the version-diagnostic number itself (bumping the version does not, by itself, force a fetch — this was explicitly clarified to the user earlier in this project's history).

## Suspected but unconfirmed causes, worth investigating

- Standard HTTP browser caching (heuristic freshness for a resource with no explicit `Cache-Control`/`ETag`/`Last-Modified` handling) — the `.htaccess` change targets exactly this, but is unvalidated.
- Some GoDaddy-side caching layer in front of shared hosting (a reverse proxy, CDN, or "cache" feature toggle in cPanel) that ignores or overrides origin `Cache-Control` headers — worth checking cPanel for any caching/CDN feature that might need disabling for this specific folder.
- iOS/WebKit-specific behavior for **standalone (home-screen) web apps** distinct from regular Safari tabs — Apple is known to apply more aggressive resource/network throttling and different lifecycle rules to backgrounded "apps" (including PWAs) than to ordinary backgrounded Safari tabs. If true, this might require a different strategy than pure HTTP cache-control (e.g., explicit `manifest.json` tuning, testing whether `display: standalone` vs `browser` in the manifest changes behavior, or determining if there's an Apple-specific meta tag/header that affects this).
- Possibly worth testing whether the exact same deploy, opened in a **normal Safari tab** (not the home-screen icon) on the same iPhone, shows the update immediately — if yes, this conclusively isolates the bug to iOS's standalone-PWA mode specifically rather than general HTTP caching, and rules the `.htaccess` fix in/out cleanly.

## Relevant files for context

- `e:\flutter_projects\MultiProViewer\web\index.html` — has the service-worker-cleanup script (see #2 above) and the PWA install-prompt banner (unrelated feature, don't touch).
- `e:\flutter_projects\MultiProViewer\web\.htaccess` — the new cache-control rule (see #3 above).
- `e:\flutter_projects\MultiProViewer\web\manifest.json` — PWA manifest, not yet investigated as part of this problem; worth checking `display` mode and any caching-relevant fields.
- `e:\flutter_projects\MultiProViewer\lib\screens\version_info_screen.dart` and `e:\flutter_projects\MultiProViewer\pubspec.yaml` (`version:` field) — the diagnostic tool described in #4.
- Build command is currently run manually via PowerShell (not Bash — Bash/MSYS on this Windows dev machine mangles the leading-slash `--base-href` flag into a Windows path).

## What NOT to do

- Do not silently re-enable the Flutter service worker (i.e. remove `--pwa-strategy=none` or add back `serviceWorkerSettings`) without first confirming the original WebKit service-worker-fetch-hang bug (the "blank page forever" / "buffering forever" incidents) is actually fixed some other way — reintroducing a service worker risks bringing that back.
- Do not assume a fix works from a single successful test — this bug's own history shows it can appear to "self-heal" after an unpredictable delay, which can easily be mistaken for a fix actually working. Confirm reliability across several consecutive deploy → cold-start cycles, ideally with the version-diagnostic screen, before declaring success.
