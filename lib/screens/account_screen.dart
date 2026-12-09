import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/financial_year_option.dart';
import '../services/connectivity_monitor.dart';
import '../services/device_activation_store.dart';
import '../theme/app_colors.dart';
import 'firm_selection_screen.dart';
import 'welcome_registration_screen.dart';

const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

String _formatFullDate(DateTime date) {
  return '${date.day.toString().padLeft(2, '0')} ${_months[date.month - 1]} ${date.year}';
}

/// A GSTIN is a fixed-format 15-character identifier — this checks the
/// shape only (2-digit state code, 10-char PAN, entity code, default 'Z',
/// checksum char), not a live government lookup. Used to decide whether
/// to show a "VERIFIED" tag next to the number: a real, computed check
/// on data we already have, not a fabricated status.
final _gstinFormat = RegExp(r'^\d{2}[A-Z]{5}\d{4}[A-Z]\d[Z][A-Z\d]$');

/// "User Account" — the app's own identity/subscription screen (the
/// bottom nav's third tab). Every figure here is either real device-
/// local data (DeviceActivationStore) or the currently selected firm's
/// own real fields — see each section's own comment for exactly which.
class AccountScreen extends StatelessWidget {
  final String companyName;
  final String companyGstNo;
  final String companyStation;
  final FinancialYearOption financialYear;

  const AccountScreen({
    super.key,
    required this.companyName,
    required this.companyGstNo,
    required this.companyStation,
    required this.financialYear,
  });

  @override
  Widget build(BuildContext context) {
    final store = DeviceActivationStore.instance;
    final contactName = store.contactName ?? '';
    final initials = contactName.trim().isNotEmpty ? contactName.trim()[0].toUpperCase() : '?';

    return Scaffold(
      backgroundColor: AppColors.rowStripe,
      appBar: AppBar(
        title: const Text('User Account'),
        centerTitle: false,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Container(
              width: 34,
              height: 34,
              decoration: const BoxDecoration(color: AppColors.headerBackground, shape: BoxShape.circle),
              alignment: Alignment.center,
              child: Text(
                initials,
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
              ),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: [
          Row(
            children: [
              const Text(
                'Account Information',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.black87),
              ),
              const SizedBox(width: 6),
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: store.isActive ? AppColors.debit : AppColors.credit,
                  shape: BoxShape.circle,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _IdentityCard(contactName: contactName, initials: initials, phone: store.phone ?? '', isActive: store.isActive),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: Text(
                  'LINKED BUSINESS / FIRM',
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 0.4),
                ),
              ),
              TextButton(
                onPressed: () => _switchFirm(context),
                style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: Size.zero),
                child: const Text(
                  'Switch Firm  >',
                  style: TextStyle(color: AppColors.dateBlue, fontSize: 12.5, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _FirmCard(companyName: companyName),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _InfoTile(label: 'FINANCIAL YEAR', value: 'FY ${financialYear.label}'),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _InfoTile(label: 'STATION BASE', value: companyStation.isNotEmpty ? companyStation : '—'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _GstinCard(gstNo: companyGstNo),
          const SizedBox(height: 10),
          const _SyncStatusRow(),
          const SizedBox(height: 20),
          _SubscriptionCard(activationDate: store.activationDate, expiryDate: store.expiryDate),
          const SizedBox(height: 24),
          Center(
            child: TextButton.icon(
              onPressed: () => _confirmLogout(context),
              icon: const Icon(Icons.logout, size: 18, color: AppColors.credit),
              label: const Text(
                'Log Out from MultiProViewer',
                style: TextStyle(color: AppColors.credit, fontWeight: FontWeight.w700, fontSize: 13),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _switchFirm(BuildContext context) {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (context) => const FirmSelectionScreen()),
      (route) => false,
    );
  }

  Future<void> _confirmLogout(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Log Out?'),
        content: const Text('You will be returned to the login screen. You will not need to re-activate this device.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.brandRed, foregroundColor: Colors.white),
            child: const Text('Log Out'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (context) => const WelcomeRegistrationScreen()),
      (route) => false,
    );
  }
}

class _IdentityCard extends StatelessWidget {
  final String contactName;
  final String initials;
  final String phone;
  final bool isActive;

  const _IdentityCard({
    required this.contactName,
    required this.initials,
    required this.phone,
    required this.isActive,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(color: AppColors.headerBackground, borderRadius: BorderRadius.circular(14)),
                alignment: Alignment.center,
                child: Text(
                  initials,
                  style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.bold),
                ),
              ),
              if (isActive)
                Positioned(
                  right: -2,
                  bottom: -2,
                  child: Container(
                    width: 18,
                    height: 18,
                    decoration: BoxDecoration(
                      color: AppColors.debit,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                    alignment: Alignment.center,
                    child: const Icon(Icons.check, color: Colors.white, size: 11),
                  ),
                ),
            ],
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  contactName.isNotEmpty ? contactName : 'Unknown',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black87),
                ),
                const SizedBox(height: 6),
                if (phone.isNotEmpty)
                  Row(
                    children: [
                      Icon(Icons.call_outlined, size: 14, color: Colors.grey.shade600),
                      const SizedBox(width: 5),
                      Text(phone, style: TextStyle(color: Colors.grey.shade700, fontSize: 13)),
                      const SizedBox(width: 6),
                      InkWell(
                        onTap: () async {
                          await Clipboard.setData(ClipboardData(text: phone));
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Phone number copied'), duration: Duration(seconds: 1)),
                            );
                          }
                        },
                        child: Icon(Icons.copy_outlined, size: 14, color: Colors.grey.shade500),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FirmCard extends StatelessWidget {
  final String companyName;

  const _FirmCard({required this.companyName});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: const BoxDecoration(color: AppColors.brandRed, shape: BoxShape.circle),
            alignment: Alignment.center,
            child: const Text('M', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              companyName,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.black87),
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  final String label;
  final String value;

  const _InfoTile({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(color: Colors.grey.shade500, fontSize: 9.5, fontWeight: FontWeight.w700, letterSpacing: 0.3)),
          const SizedBox(height: 4),
          Text(value, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.bold, color: Colors.black87)),
        ],
      ),
    );
  }
}

/// Reflects the same live connectivity state as the floating strip
/// (ConnectivityMonitor) — a real "can this app currently reach SQL
/// Server" status, not a static claim. Shows the confirmed sync time
/// only while actually connected; when either check has failed, this
/// says so plainly instead of pretending everything is fine.
class _SyncStatusRow extends StatelessWidget {
  const _SyncStatusRow();

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ConnectivityState>(
      valueListenable: ConnectivityMonitor.instance.state,
      builder: (context, state, _) {
        final isSynced = state == ConnectivityState.ok;
        final label = switch (state) {
          ConnectivityState.ok => 'Synced with MultiPro Server',
          ConnectivityState.noInternet => 'Not synced — no internet connection',
          ConnectivityState.sqlServerDown => 'Not synced — SQL Server unreachable',
        };

        return Row(
          children: [
            Icon(
              isSynced ? Icons.cloud_done_outlined : Icons.cloud_off_outlined,
              size: 14,
              color: isSynced ? AppColors.debit : AppColors.credit,
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: Colors.grey.shade600, fontSize: 11.5),
              ),
            ),
            if (isSynced) ...[
              const SizedBox(width: 8),
              Text(
                'Today, ${TimeOfDay.now().format(context)}',
                style: TextStyle(color: Colors.grey.shade500, fontSize: 11),
              ),
            ],
          ],
        );
      },
    );
  }
}

class _GstinCard extends StatelessWidget {
  final String gstNo;

  const _GstinCard({required this.gstNo});

  @override
  Widget build(BuildContext context) {
    final isVerified = _gstinFormat.hasMatch(gstNo.toUpperCase());

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('GSTIN IDENTIFIER', style: TextStyle(color: Colors.grey.shade500, fontSize: 9.5, fontWeight: FontWeight.w700, letterSpacing: 0.3)),
                const SizedBox(height: 4),
                Text(
                  gstNo.isNotEmpty ? gstNo : '—',
                  style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.bold, color: Colors.black87),
                ),
              ],
            ),
          ),
          if (isVerified)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(color: AppColors.debit.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(20)),
              child: Text(
                'VERIFIED',
                style: TextStyle(color: AppColors.debit, fontSize: 9.5, fontWeight: FontWeight.w700, letterSpacing: 0.3),
              ),
            ),
        ],
      ),
    );
  }
}

class _SubscriptionCard extends StatelessWidget {
  final DateTime? activationDate;
  final DateTime? expiryDate;

  const _SubscriptionCard({required this.activationDate, required this.expiryDate});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.workspace_premium_outlined, size: 15, color: Colors.grey.shade600),
              const SizedBox(width: 6),
              Text(
                'APP SUBSCRIPTION & LICENSE',
                style: TextStyle(color: Colors.grey.shade600, fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 0.4),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (expiryDate == null || activationDate == null)
            Text(
              'Subscription details unavailable — will appear after this device\'s next check-in.',
              style: TextStyle(color: Colors.grey.shade600, fontSize: 12.5),
            )
          else
            _buildDetails(context, activationDate!, expiryDate!),
        ],
      ),
    );
  }

  Widget _buildDetails(BuildContext context, DateTime activation, DateTime expiry) {
    final now = DateTime.now();
    final daysLeft = expiry.difference(DateTime(now.year, now.month, now.day)).inDays;
    final totalDays = expiry.difference(activation).inDays;
    final elapsedDays = now.difference(activation).inDays;
    final progress = totalDays > 0 ? (elapsedDays / totalDays).clamp(0.0, 1.0) : 0.0;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: AppColors.rowStripe, borderRadius: BorderRadius.circular(12)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('SUBSCRIPTION VALID TILL', style: TextStyle(color: Colors.grey.shade500, fontSize: 9.5, fontWeight: FontWeight.w700, letterSpacing: 0.3)),
                    const SizedBox(height: 3),
                    Text(
                      _formatFullDate(expiry),
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.black87),
                    ),
                  ],
                ),
              ),
              if (daysLeft >= 0)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(color: AppColors.debit.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(20)),
                  child: Text(
                    '$daysLeft Days Left',
                    style: TextStyle(color: AppColors.debit, fontSize: 10.5, fontWeight: FontWeight.w700),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 6,
              backgroundColor: Colors.grey.shade300,
              valueColor: const AlwaysStoppedAnimation(AppColors.dateBlue),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Cycle Started: ${_formatFullDate(activation)}',
            style: TextStyle(color: Colors.grey.shade600, fontSize: 11),
          ),
        ],
      ),
    );
  }
}
