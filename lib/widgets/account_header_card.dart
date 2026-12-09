import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../utils/indian_number_format.dart';
import 'period_picker_pill.dart';

class AccountHeaderCard extends StatelessWidget {
  final String accountHolder;
  final String accountSubtitle;
  final double closingBalance;
  final String closingBalanceType;
  final DateTime periodFrom;
  final DateTime periodTo;
  final VoidCallback onEditPeriod;
  final double horizontalPadding;

  const AccountHeaderCard({
    super.key,
    required this.accountHolder,
    required this.accountSubtitle,
    required this.closingBalance,
    required this.closingBalanceType,
    required this.periodFrom,
    required this.periodTo,
    required this.onEditPeriod,
    this.horizontalPadding = 16,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(horizontalPadding, 12, horizontalPadding, 0),
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          color: AppColors.headerBackground,
          borderRadius: BorderRadius.circular(18),
        ),
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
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
                      Text(
                        'ACCOUNT HOLDER',
                        style: TextStyle(color: Colors.white.withValues(alpha: 0.5), fontSize: 9, letterSpacing: 0.5),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        accountHolder,
                        style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    'BANK ACCOUNTS',
                    style: TextStyle(color: Colors.white.withValues(alpha: 0.7), fontSize: 9, fontWeight: FontWeight.w600, letterSpacing: 0.3),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Icon(Icons.account_balance_outlined, size: 13, color: Colors.white.withValues(alpha: 0.6)),
                const SizedBox(width: 5),
                Text(
                  accountSubtitle,
                  style: TextStyle(color: Colors.white.withValues(alpha: 0.7), fontSize: 11.5),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              'NET BALANCE',
              style: TextStyle(color: Colors.white.withValues(alpha: 0.5), fontSize: 9, letterSpacing: 0.5),
            ),
            const SizedBox(height: 3),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(
                    formatIndianAmount(closingBalance),
                    style: const TextStyle(color: AppColors.balanceOrange, fontSize: 19, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(width: 5),
                  Text(
                    closingBalanceType,
                    style: const TextStyle(color: AppColors.balanceOrange, fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            PeriodPickerPill(
              label: '${_formatDate(periodFrom)} - ${_formatDate(periodTo)}',
              onTap: onEditPeriod,
            ),
          ],
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    return '$day/$month/${date.year}';
  }
}
