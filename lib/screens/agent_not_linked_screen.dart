import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

/// Shown instead of MainMenuScreen when an Agent device's registered
/// phone number doesn't match any AccountMaster.MobileNo1 row in the
/// selected firm's database (see AgentAccountRepository). Deliberately
/// has no way forward except going back and picking a different
/// firm/company — this is a configuration problem only MultiPro Software
/// can fix (linking the phone number to an account), not something the
/// agent can self-resolve.
class AgentNotLinkedScreen extends StatelessWidget {
  /// Not shown to the customer — a technical detail (the exact lookup
  /// failure reason: no phone saved, no AccountMaster match, or a raw
  /// network/server error) surfaced only for support/debugging, e.g. by
  /// screenshotting this screen.
  final String? debugReason;

  const AgentNotLinkedScreen({super.key, this.debugReason});

  @override
  Widget build(BuildContext context) {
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
                        Container(
                          width: 72,
                          height: 72,
                          decoration: BoxDecoration(
                            color: AppColors.credit.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          alignment: Alignment.center,
                          child: const Icon(Icons.person_off_outlined, color: AppColors.credit, size: 38),
                        ),
                        const SizedBox(height: 24),
                        const Text(
                          'Account Not Linked',
                          style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.black87),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Your mobile number is not attached with the account. Contact MultiPro Software.',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 13, color: Colors.black54, height: 1.4),
                        ),
                        if (debugReason != null) ...[
                          const SizedBox(height: 12),
                          SelectableText(
                            debugReason!,
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 11, color: Colors.grey.shade500, height: 1.4),
                          ),
                        ],
                        const SizedBox(height: 20),
                        SizedBox(
                          width: double.infinity,
                          height: 52,
                          child: OutlinedButton(
                            onPressed: () => Navigator.of(context).pop(),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.black87,
                              side: BorderSide(color: Colors.grey.shade300),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            child: const Text('Go Back', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                          ),
                        ),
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
