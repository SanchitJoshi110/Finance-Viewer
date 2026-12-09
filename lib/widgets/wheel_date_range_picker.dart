import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

/// Scroll-wheel period picker (two day/month/year wheels) — replaces
/// Flutter's built-in `showDateRangePicker` calendar grid, which users
/// found confusing (two taps on a small grid to set a range). Bounded by
/// [firstDate]/[lastDate] the same way; returns null if dismissed without
/// confirming.
Future<DateTimeRange?> showWheelDateRangePicker({
  required BuildContext context,
  required DateTime firstDate,
  required DateTime lastDate,
  required DateTimeRange initialDateRange,
}) {
  return showModalBottomSheet<DateTimeRange>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (context) => _WheelDateRangePickerSheet(
      firstDate: firstDate,
      lastDate: lastDate,
      initialDateRange: initialDateRange,
    ),
  );
}

const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

String _formatShort(DateTime date) {
  final day = date.day.toString().padLeft(2, '0');
  return '$day ${_months[date.month - 1]} ${date.year}';
}

class _WheelDateRangePickerSheet extends StatefulWidget {
  final DateTime firstDate;
  final DateTime lastDate;
  final DateTimeRange initialDateRange;

  const _WheelDateRangePickerSheet({
    required this.firstDate,
    required this.lastDate,
    required this.initialDateRange,
  });

  @override
  State<_WheelDateRangePickerSheet> createState() => _WheelDateRangePickerSheetState();
}

class _WheelDateRangePickerSheetState extends State<_WheelDateRangePickerSheet> {
  late DateTime _from;
  late DateTime _to;

  @override
  void initState() {
    super.initState();
    _from = _clamp(widget.initialDateRange.start);
    _to = _clamp(widget.initialDateRange.end);
  }

  DateTime _clamp(DateTime date) {
    if (date.isBefore(widget.firstDate)) return widget.firstDate;
    if (date.isAfter(widget.lastDate)) return widget.lastDate;
    return date;
  }

  void _confirm() {
    // Swap silently rather than rejecting — the two wheels scroll
    // independently, so "To" landing before "From" is just an in-progress
    // state, not a user error worth blocking on.
    final from = _from.isAfter(_to) ? _to : _from;
    final to = _from.isAfter(_to) ? _from : _to;
    Navigator.of(context).pop(DateTimeRange(start: from, end: to));
  }

  @override
  Widget build(BuildContext context) {
    final isReversed = _from.isAfter(_to);
    final dayCount = (isReversed ? _from.difference(_to) : _to.difference(_from)).inDays + 1;

    return SafeArea(
      child: Container(
        margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(color: Colors.black.withValues(alpha: 0.15), blurRadius: 24, offset: const Offset(0, 8)),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 10),
            Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2)),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
              child: Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: AppColors.brandRed.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    alignment: Alignment.center,
                    child: const Icon(Icons.date_range, size: 18, color: AppColors.brandRed),
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      'Select Period',
                      style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: Colors.black87),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: Icon(Icons.close, size: 20, color: Colors.grey.shade500),
                    tooltip: 'Cancel',
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                children: [
                  _WheelColumn(
                    label: 'FROM',
                    value: _from,
                    firstDate: widget.firstDate,
                    lastDate: widget.lastDate,
                    onChanged: (value) => setState(() => _from = value),
                  ),
                  const SizedBox(height: 14),
                  _WheelColumn(
                    label: 'TO',
                    value: _to,
                    firstDate: widget.firstDate,
                    lastDate: widget.lastDate,
                    onChanged: (value) => setState(() => _to = value),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.info_outline, size: 13, color: Colors.grey.shade500),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      isReversed
                          ? '${_formatShort(_to)} — ${_formatShort(_from)} · $dayCount day(s)'
                          : '${_formatShort(_from)} — ${_formatShort(_to)} · $dayCount day(s)',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12.5, color: Colors.grey.shade600, fontWeight: FontWeight.w500),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 4),
              child: SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: _confirm,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.brandRed,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: const Text('Apply', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WheelColumn extends StatelessWidget {
  final String label;
  final DateTime value;
  final DateTime firstDate;
  final DateTime lastDate;
  final ValueChanged<DateTime> onChanged;

  const _WheelColumn({
    required this.label,
    required this.value,
    required this.firstDate,
    required this.lastDate,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 0.8, color: Colors.grey.shade500),
        ),
        const SizedBox(height: 6),
        Container(
          height: 110,
          decoration: BoxDecoration(
            color: AppColors.rowStripe,
            borderRadius: BorderRadius.circular(16),
          ),
          child: CupertinoTheme(
            data: const CupertinoThemeData(
              textTheme: CupertinoTextThemeData(
                dateTimePickerTextStyle: TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: Colors.black87),
              ),
            ),
            child: CupertinoDatePicker(
              mode: CupertinoDatePickerMode.date,
              initialDateTime: value,
              minimumDate: firstDate,
              maximumDate: lastDate,
              backgroundColor: Colors.transparent,
              selectionOverlayBuilder: (context, {required columnCount, required selectedIndex}) => Container(
                margin: const EdgeInsets.symmetric(horizontal: 8),
                decoration: BoxDecoration(
                  color: AppColors.brandRed.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(10),
                  border: Border(
                    top: BorderSide(color: AppColors.brandRed.withValues(alpha: 0.25)),
                    bottom: BorderSide(color: AppColors.brandRed.withValues(alpha: 0.25)),
                  ),
                ),
              ),
              onDateTimeChanged: onChanged,
            ),
          ),
        ),
      ],
    );
  }
}
