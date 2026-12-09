import 'package:flutter/material.dart';

/// Universal "tap to change the date period" pill — calendar icon, the
/// current period label, and an edit icon, on a translucent-white chip
/// over a dark header. Used by every screen with a period selector
/// (Account Statement, Invoices, Trial Balance, Item Stock Ledger) so
/// changing the period looks and behaves identically everywhere.
class PeriodPickerPill extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const PeriodPickerPill({
    super.key,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.08),
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            children: [
              Icon(Icons.calendar_today, size: 13, color: Colors.white.withValues(alpha: 0.7)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w500),
                ),
              ),
              Icon(Icons.edit_outlined, size: 15, color: Colors.white.withValues(alpha: 0.7)),
            ],
          ),
        ),
      ),
    );
  }
}
