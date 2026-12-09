import 'dart:async';
import 'dart:convert';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import 'device_activation_store.dart';

enum ConnectivityState { ok, noInternet, sqlServerDown }

/// App-wide singleton (same lifetime pattern as DeviceActivationStore)
/// driving the floating connectivity strip. Two checks, run in order,
/// short-circuiting:
///
/// 1. Device network interface (WiFi/mobile/ethernet) via
///    connectivity_plus — instant, local, no network call. No interface
///    at all -> [ConnectivityState.noInternet], skip check 2 entirely.
///
/// 2. SQL Server reachability — one HTTP call to
///    api_sqlserver/connectivity_check.php, which just tries to open a
///    connection to this installation's assigned SQL Server host against
///    the fixed 'Company' database. If the HTTP call itself fails
///    (timeout, no response, DNS failure — we can't even reach our own
///    server), that's treated the same as "no internet" per the agreed
///    plan, since from the user's perspective it's indistinguishable. If
///    it responds but the connection inside it failed, that's a genuine
///    [ConnectivityState.sqlServerDown].
///
/// Re-checks on every connectivity_plus network-change event, plus a
/// periodic ~30s re-check while in a failure state, so the strip clears
/// itself once things recover instead of needing an app restart.
class ConnectivityMonitor {
  ConnectivityMonitor._();
  static final ConnectivityMonitor instance = ConnectivityMonitor._();

  final ValueNotifier<ConnectivityState> state = ValueNotifier(ConnectivityState.ok);

  static const _recheckInterval = Duration(seconds: 30);
  static const _sqlCheckTimeout = Duration(seconds: 8);

  StreamSubscription<List<ConnectivityResult>>? _subscription;
  Timer? _recheckTimer;
  bool _started = false;

  /// Call once, after DeviceActivationStore.load() has resolved (so
  /// sqlServerHost, if any, is already available) — see AppLauncher.
  void start() {
    if (_started) return;
    _started = true;
    unawaited(_runCheck());
    _subscription = Connectivity().onConnectivityChanged.listen((_) => _runCheck());
  }

  /// Forces an immediate re-check, ignoring the periodic timer — call
  /// this right after DeviceActivationStore.setActivated() runs anywhere
  /// (SplashScreen/WelcomeRegistrationScreen/PendingActivationScreen).
  ///
  /// Without this, the very first check after a cold boot always races
  /// ahead of the app's own activation re-sync: start() fires
  /// immediately once the store finishes loading its *previous* session's
  /// sqlServerHost, before Splash has had a chance to verify with the
  /// server and possibly update it. That produced exactly the
  /// one-boot-late symptom reported: after the assigned host changed
  /// (bad -> good, or good -> bad), the strip kept reflecting the *old*
  /// host for one full cold boot, only catching up on the next one —
  /// because nothing ever told the monitor the host it already checked
  /// with had since changed underneath it.
  void recheck() => unawaited(_runCheck());

  Future<void> _runCheck() async {
    _recheckTimer?.cancel();

    final results = await Connectivity().checkConnectivity();
    final hasNetworkInterface = results.any((r) => r != ConnectivityResult.none);
    if (!hasNetworkInterface) {
      _setState(ConnectivityState.noInternet);
      return;
    }

    final host = DeviceActivationStore.instance.sqlServerHost;
    if (host == null) {
      // Not activated yet on this device — no assigned host to check
      // against, nothing meaningful to report.
      _setState(ConnectivityState.ok);
      return;
    }

    try {
      final uri = Uri.parse('${ApiConfig.baseUrl}/connectivity_check.php').replace(
        queryParameters: {'host': host},
      );
      final response = await http.get(uri).timeout(_sqlCheckTimeout);
      if (response.statusCode != 200) {
        _setState(ConnectivityState.sqlServerDown);
        return;
      }
      final body = jsonDecode(response.body) as Map<String, dynamic>;
      _setState(body.containsKey('error') ? ConnectivityState.sqlServerDown : ConnectivityState.ok);
    } catch (_) {
      // Couldn't even reach our own server — reads the same as "no
      // internet" to the user, so report it the same way.
      _setState(ConnectivityState.noInternet);
    }
  }

  void _setState(ConnectivityState value) {
    state.value = value;
    if (value != ConnectivityState.ok) {
      _recheckTimer = Timer(_recheckInterval, _runCheck);
    }
  }

  @visibleForTesting
  void dispose() {
    _subscription?.cancel();
    _recheckTimer?.cancel();
    _started = false;
  }
}
