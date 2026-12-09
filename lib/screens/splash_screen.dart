import 'package:flutter/material.dart';
import '../services/activation_repository.dart';
import '../services/app_update_repository.dart';
import '../services/connectivity_monitor.dart';
import '../services/device_activation_store.dart';
import '../services/http_activation_repository.dart';
import '../services/sql_server_client.dart';
import '../theme/app_colors.dart';
import 'firm_selection_screen.dart';
import 'pending_activation_screen.dart';
import 'update_required_screen.dart';

/// First screen shown on app launch. Kicks off the SQL Server connection
/// in the background (best-effort) so it's already warm by the time the
/// user reaches the Statement screen. Also re-verifies this installation's
/// activation status with the server on every launch (see
/// DeviceActivationStore) — the only place that ever re-checks once a
/// device is already cached as active, so a remote deactivation actually
/// takes effect. Falls back to the cached state if the check can't be
/// reached (fail open — no lockout just for being offline). Either way,
/// navigation happens once the loading bar finishes.
/// Outcome of SplashScreen's re-check with the server — see
/// [_SplashScreenState._checkStillActive].
enum _ActivationCheckResult { active, deactivated, deviceMismatch }

class SplashScreen extends StatefulWidget {
  final ActivationRepository? repository;

  const SplashScreen({super.key, this.repository});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late final ActivationRepository _repository = widget.repository ?? HttpActivationRepository();
  late final AppUpdateRepository _updateRepository = AppUpdateRepository();
  late final AnimationController _progressController;

  @override
  void initState() {
    super.initState();
    SqlServerClient.instance.warmUp();

    _progressController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    );

    _resolveDestination();
  }

  Future<void> _resolveDestination() async {
    final progressFuture = _progressController.forward();
    final updateFuture = _updateRepository.checkForUpdate();
    final resultFuture = _checkStillActive();
    await progressFuture;
    final update = await updateFuture;
    if (!mounted) return;

    if (update != null) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (context) => UpdateRequiredScreen(update: update)),
      );
      return;
    }

    final result = await resultFuture;
    if (!mounted) return;

    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (context) => switch (result) {
          _ActivationCheckResult.active => const FirmSelectionScreen(),
          _ActivationCheckResult.deactivated => const PendingActivationScreen(deactivated: true),
          _ActivationCheckResult.deviceMismatch => const PendingActivationScreen(deviceMismatch: true),
        },
      ),
    );
  }

  /// Re-checks activation with the server. Fails open on any
  /// error/timeout (keeps the existing cached state, resolving as
  /// `active`) since an unreachable server shouldn't lock out an
  /// otherwise-legitimate customer. Relies on checkStatus's own 15s HTTP
  /// timeout rather than imposing a tighter one here — a shorter outer
  /// timeout would cut the request off before that budget is used, making
  /// this cold-start re-check (and so the IP it picks up) fail far more
  /// often than the server's actual reachability warrants.
  Future<_ActivationCheckResult> _checkStillActive() async {
    final store = DeviceActivationStore.instance;
    final registrationId = store.registrationId;
    if (registrationId == null) return _ActivationCheckResult.active;

    try {
      final status = await _repository.checkStatus(registrationId);
      if (status.username != null) await store.setContactName(status.username!);
      if (status.phone != null && status.phone!.isNotEmpty) await store.setPhone(status.phone!);
      await store.setIsAgent(status.isAgent);
      await store.setSubscriptionWindow(activationDate: status.activationDate, expiryDate: status.expiryDate);
      if (status.isActive && status.ip != null) {
        await store.setActivated(status.ip!);
        ConnectivityMonitor.instance.recheck();
        return _ActivationCheckResult.active;
      }
      if (status.deviceMismatch) {
        await store.setDeactivated(deviceMismatch: true);
        return _ActivationCheckResult.deviceMismatch;
      }
      await store.setDeactivated();
      return _ActivationCheckResult.deactivated;
    } catch (_) {
      return _ActivationCheckResult.active;
    }
  }

  @override
  void dispose() {
    _progressController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: AppColors.backgroundGradient,
        ),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 110,
                height: 110,
                decoration: const BoxDecoration(
                  color: AppColors.brandRed,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: const Text(
                  'M',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 52),
                ),
              ),
              const SizedBox(height: 28),
              const Text(
                'MultiPro Software',
                style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Colors.black87),
              ),
              const SizedBox(height: 14),
              Text(
                'Accurate statements for the\nmodern enterprise.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: 60,
                height: 3,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(2),
                  child: AnimatedBuilder(
                    animation: _progressController,
                    builder: (context, child) => LinearProgressIndicator(
                      value: _progressController.value,
                      minHeight: 3,
                      backgroundColor: Colors.grey.shade300,
                      valueColor: const AlwaysStoppedAnimation(Colors.black87),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 140),
            ],
          ),
        ),
      ),
    );
  }
}
