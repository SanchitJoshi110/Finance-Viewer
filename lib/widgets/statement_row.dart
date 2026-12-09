import 'package:flutter/material.dart';
import '../models/statement_entry.dart';
import '../theme/app_colors.dart';
import '../utils/indian_number_format.dart';

class StatementRow extends StatelessWidget {
  final StatementEntry entry;
  final bool isStriped;
  final double horizontalPadding;
  final bool showBalanceColumn;

  const StatementRow({
    super.key,
    required this.entry,
    required this.isStriped,
    this.horizontalPadding = 16,
    this.showBalanceColumn = false,
  });

  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    final year = date.year.toString().substring(2);
    return '$day/$month/$year';
  }

  @override
  Widget build(BuildContext context) {
    final isDebit = entry.type == EntryType.debit;
    final amountText = formatIndianAmount(entry.amount);
    final balanceText = '${formatIndianAmount(entry.runningBalance)} ${entry.runningBalanceType}';

    return Container(
      color: isStriped ? AppColors.rowStripe : Colors.white,
      padding: EdgeInsets.symmetric(horizontal: horizontalPadding, vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 2,
                child: Text(
                  _formatDate(entry.date),
                  style: const TextStyle(color: AppColors.dateBlue, fontSize: 12, fontWeight: FontWeight.w600),
                ),
              ),
              Expanded(
                flex: showBalanceColumn ? 3 : 4,
                child: Text(
                  entry.particulars,
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.black87),
                ),
              ),
              // FittedBox(scaleDown): Indian-grouped amounts carry extra
              // commas, so a lakh/crore-scale figure can be wider than its
              // narrow-phone column — shrink it slightly rather than wrap
              // onto a second line (small amounts render at full size).
              Expanded(
                flex: 2,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: Text(
                    isDebit ? amountText : '',
                    textAlign: TextAlign.right,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.debit,
                    ),
                  ),
                ),
              ),
              Expanded(
                flex: 2,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: Text(
                    isDebit ? '' : amountText,
                    textAlign: TextAlign.right,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.credit,
                    ),
                  ),
                ),
              ),
              if (showBalanceColumn)
                Expanded(
                  flex: 2,
                  child: Text(
                    balanceText,
                    textAlign: TextAlign.right,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Colors.black87,
                    ),
                  ),
                ),
            ],
          ),
          if (!showBalanceColumn) ...[
            const SizedBox(height: 3),
            Align(
              alignment: Alignment.centerRight,
              child: Text(
                'Bal: $balanceText',
                style: TextStyle(fontSize: 10, fontWeight: FontWeight.w500, color: Colors.grey.shade600),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
