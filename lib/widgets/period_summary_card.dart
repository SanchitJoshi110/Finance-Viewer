import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../utils/indian_number_format.dart';

class PeriodSummaryCard extends StatelessWidget {
  final int transactionCount;
  final double totalDebit;
  final double totalCredit;
  final double closingBalance;
  final String closingBalanceType;
  final double horizontalPadding;

  const PeriodSummaryCard({
    super.key,
    required this.transactionCount,
    required this.totalDebit,
    required this.totalCredit,
    required this.closingBalance,
    required this.closingBalanceType,
    this.horizontalPadding = 16,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(horizontalPadding, 12, horizontalPadding, 16),
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          color: AppColors.summaryBackground,
          borderRadius: BorderRadius.circular(18),
        ),
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  'PERIOD SUMMARY',
                  style: TextStyle(color: Colors.white.withValues(alpha: 0.6), fontSize: 11, letterSpacing: 0.5),
                ),
                const Spacer(),
                Text(
                  '$transactionCount Transactions',
                  style: TextStyle(color: Colors.white.withValues(alpha: 0.5), fontSize: 10, fontWeight: FontWeight.w500),
                ),
              ],
            ),
            const SizedBox(height: 10),
            _SummaryLine(
              label: 'Total Debits (-)',
              value: totalDebit,
              color: AppColors.debit,
            ),
            const SizedBox(height: 6),
            _SummaryLine(
              label: 'Total Credits (+)',
              value: totalCredit,
              color: AppColors.credit,
            ),
            const SizedBox(height: 10),
            const Divider(color: Colors.white24, height: 1),
            const SizedBox(height: 10),
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Closing Balance',
                    style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    '${formatIndianAmount(closingBalance)} $closingBalanceType',
                    textAlign: TextAlign.right,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.balanceOrange,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryLine extends StatelessWidget {
  final String label;
  final double value;
  final Color color;

  const _SummaryLine({required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(label, style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 13)),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            formatIndianAmount(value),
            textAlign: TextAlign.right,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: color, fontSize: 13, fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}
