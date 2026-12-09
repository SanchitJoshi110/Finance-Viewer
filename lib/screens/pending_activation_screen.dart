import 'package:flutter/material.dart';
import '../services/activation_repository.dart';
import '../services/connectivity_monitor.dart';
import '../services/device_activation_store.dart';
import '../services/http_activation_repository.dart';
import '../theme/app_colors.dart';
import 'firm_selection_screen.dart';

/// Shown after registration, and on every launch after that until this
/// installation is activated (see AppLauncher in main.dart) — also the
/// screen SplashScreen redirects to if it discovers a remote deactivation
/// (see [deactivated]). Checks activation status once on load; if the
/// onboarding team has since set IsActive=1 with an IP, shows a
/// congratulations message and moves on to FirmSelectionScreen using that
/// IP as this device's SQL Server host (DeviceActivationStore.setActivated).
/// Otherwise stays on this "under review"/"deactivated" screen, matching
/// the provided mockup.
class PendingActivationScreen extends StatefulWidget {
  final ActivationRepository? repository;

  /// True when this device was previously activated and has since been
  /// revoked server-side (IsActive set back to 0) — shows a red
  /// "Access Deactivated" variant instead of the generic first-time
  /// "under review" one. Set by AppLauncher/SplashScreen.
  final bool deactivated;

  /// True when this row belongs to a different device now (see
  /// DeviceIdProvider/register.php's per-device rows) — same red visual
  /// as [deactivated], different copy explaining it's a device-
  /// authorization issue, not an admin deactivation.
  final bool deviceMismatch;

  const PendingActivationScreen({
    super.key,
    this.repository,
    this.deactivated = false,
    this.deviceMismatch = false,
  });

  @override
  State<PendingActivationScreen> createState() => _PendingActivationScreenState();
}

class _PendingActivationScreenState extends State<PendingActivationScreen>
    with SingleTickerProviderStateMixin {
  late final ActivationRepository _repository = widget.repository ?? HttpActivationRepository();
  late final AnimationController _pulseController;

  bool _checking = true;
  bool _justActivated = false;
  String? _checkError;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);
    _checkStatus();
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  Future<void> _checkStatus() async {
    final registrationId = DeviceActivationStore.instance.registrationId;
    if (registrationId == null) {
      // Shouldn't happen (AppLauncher only routes here once registered),
      // but fail safe by just showing the pending state rather than crash.
      setState(() => _checking = false);
      return;
    }

    try {
      final status = await _repository.checkStatus(registrationId);
      if (!mounted) return;

      if (status.username != null) await DeviceActivationStore.instance.setContactName(status.username!);
      await DeviceActivationStore.instance.setSubscriptionWindow(
        activationDate: status.activationDate,
        expiryDate: status.expiryDate,
      );

      if (status.isActive && status.ip != null) {
        await DeviceActivationStore.instance.setActivated(status.ip!);
        ConnectivityMonitor.instance.recheck();
        _pulseController.stop();
        setState(() {
          _checking = false;
          _justActivated = true;
        });
        await Future.delayed(const Duration(seconds: 2));
        if (!mounted) return;
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (context) => const FirmSelectionScreen()),
        );
      } else {
        if (widget.deactivated || widget.deviceMismatch) _pulseController.stop();
        setState(() => _checking = false);
      }
    } catch (error) {
      if (!mounted) return;
      // Best-effort: an unreachable server on the pending screen just
      // means "still pending" as far as the customer can tell — no
      // internet-connection dialog here, this isn't a user-initiated
      // action.
      setState(() {
        _checking = false;
        _checkError = error.toString();
      });
    }
  }

  void _showContactSupport() {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Contact Support'),
        content: const Text(
          'To activate your account, please reach out to the MultiPro Software '
          'onboarding team at support@multiprosoftware.net.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _refresh() {
    setState(() {
      _checking = true;
      _checkError = null;
    });
    _checkStatus();
  }

  @override
  Widget build(BuildContext context) {
    final showDeactivated = (widget.deactivated || widget.deviceMismatch) && !_justActivated;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(gradient: AppColors.backgroundGradient),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(28),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.06),
                          blurRadius: 24,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        _AnimatedStatusIcon(
                          controller: _pulseController,
                          settled: _justActivated,
                          deactivated: showDeactivated && !_checking,
                        ),
                        const SizedBox(height: 24),
                        Text(
                          _justActivated
                              ? 'You\'re All Set!'
                              : widget.deviceMismatch
                                  ? 'Device Not Authorized'
                                  : showDeactivated
                                      ? 'Access Deactivated'
                                      : 'Details Submitted',
                          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.black87),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _justActivated
                              ? 'Your account has been verified and activated.'
                              : widget.deviceMismatch
                                  ? 'This device is no longer authorized to use this account.'
                                  : showDeactivated
                                      ? 'Your account access has been deactivated by our onboarding team.'
                                      : 'Your application is currently under review by our onboarding team.',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 13, color: Colors.grey.shade600, height: 1.4),
                        ),
                        const SizedBox(height: 20),
                        if (_justActivated)
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: AppColors.debit.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(Icons.celebration, color: AppColors.debit, size: 18),
                                const SizedBox(width: 8),
                                Flexible(
                                  child: Text(
                                    'Your app is now active',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: AppColors.debit,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 14,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          )
                        else ...[
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: showDeactivated ? AppColors.credit.withValues(alpha: 0.1) : Colors.grey.shade100,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  showDeactivated ? 'Action Required' : 'Next Step',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: showDeactivated ? AppColors.credit : Colors.grey.shade700,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text.rich(
                                  TextSpan(
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: showDeactivated ? AppColors.credit : Colors.grey.shade700,
                                      height: 1.4,
                                    ),
                                    children: [
                                      const TextSpan(text: 'Please contact '),
                                      TextSpan(
                                        text: 'MultiPro Software',
                                        style: TextStyle(
                                          color: showDeactivated ? AppColors.credit : AppColors.actionPill,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      TextSpan(
                                        text: widget.deviceMismatch
                                            ? ' to authorize this device.'
                                            : showDeactivated
                                                ? ' to reactivate your account.'
                                                : ' to activate your full suite of tools.',
                                      ),
                                    ],
                                  ),
                                ),
                                if (_checkError != null) ...[
                                  const SizedBox(height: 8),
                                  Text(
                                    'Could not check activation status (will retry next launch).',
                                    style: TextStyle(fontSize: 11, color: Colors.grey.shade500),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(height: 20),
                          SizedBox(
                            height: 52,
                            child: ElevatedButton(
                              onPressed: _checking ? null : _showContactSupport,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: showDeactivated ? AppColors.credit : Colors.black,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              ),
                              child: const Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.support_agent, size: 18),
                                  SizedBox(width: 8),
                                  Text('Contact Support', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                                ],
                              ),
                            ),
                          ),
                          if (!showDeactivated) ...[
                            const SizedBox(height: 14),
                            TextButton.icon(
                              onPressed: _checking ? null : _refresh,
                              icon: Icon(Icons.refresh, size: 16, color: Colors.grey.shade600),
                              label: Text(
                                'Refresh',
                                style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                              ),
                            ),
                          ],
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.circle, size: 4, color: Colors.grey.shade400),
                      const SizedBox(width: 8),
                      Text(
                        'MULTIPRO SOFTWARE',
                        style: TextStyle(fontSize: 11, letterSpacing: 1, color: Colors.grey.shade500),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AnimatedStatusIcon extends StatelessWidget {
  final AnimationController controller;
  final bool settled;
  final bool deactivated;

  const _AnimatedStatusIcon({
    required this.controller,
    required this.settled,
    this.deactivated = false,
  });

  @override
  Widget build(BuildContext context) {
    if (settled) {
      return Container(
        width: 72,
        height: 72,
        decoration: BoxDecoration(
          color: AppColors.debit.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(20),
        ),
        alignment: Alignment.center,
        child: const Icon(Icons.check_circle, color: AppColors.debit, size: 38),
      );
    }

    if (deactivated) {
      return Container(
        width: 72,
        height: 72,
        decoration: BoxDecoration(
          color: AppColors.credit.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(20),
        ),
        alignment: Alignment.center,
        child: const Icon(Icons.block, color: AppColors.credit, size: 38),
      );
    }

    return AnimatedBuilder(
      animation: controller,
      builder: (context, child) {
        final scale = 1.0 + (controller.value * 0.1);
        final opacity = 0.6 + (controller.value * 0.4);
        return Transform.scale(
          scale: scale,
          child: Opacity(opacity: opacity, child: child),
        );
      },
      child: Container(
        width: 72,
        height: 72,
        decoration: BoxDecoration(
          color: AppColors.actionPill.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(20),
        ),
        alignment: Alignment.center,
        child: const Icon(Icons.shield_outlined, color: AppColors.actionPill, size: 34),
      ),
    );
  }
}
