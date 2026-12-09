import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

/// Universal "Export PDF" action — a filled blue pill button, replacing
/// the small icon-only button that used to sit in each screen's own
/// header bar. Used by every screen with a PDF export (Bill/Credit Note
/// Detail, Trial Balance, Item Stock Ledger) so the action looks and
/// behaves identically everywhere. `null` (no export available yet, or
/// not permitted on this device) hides the button entirely rather than
/// showing it disabled.
class ExportPdfButton extends StatelessWidget {
  final VoidCallback? onPressed;

  const ExportPdfButton({super.key, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    if (onPressed == null) return const SizedBox.shrink();

    return ElevatedButton.icon(
      onPressed: onPressed,
      icon: const Icon(Icons.picture_as_pdf_outlined, size: 15),
      label: const Text('Export PDF'),
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.dateBlue,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        elevation: 0,
      ),
    );
  }
}
