import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

class ActionButtonsBar extends StatelessWidget {
  final VoidCallback? onFilters;
  final VoidCallback? onExportPdf;
  final VoidCallback? onSearch;
  final double horizontalPadding;

  const ActionButtonsBar({
    super.key,
    this.onFilters,
    this.onExportPdf,
    this.onSearch,
    this.horizontalPadding = 16,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: horizontalPadding, vertical: 10),
      child: Row(
        children: [
          // "Filters" reuses the existing statement-period picker — this
          // screen has no separate filtering feature of its own, and
          // changing the period is the closest existing functionality to
          // occupy this slot.
          Expanded(
            child: _ActionPill(icon: Icons.tune, label: 'Filters', onTap: onFilters),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _ActionPill(icon: Icons.picture_as_pdf_outlined, label: 'Export PDF', onTap: onExportPdf),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _ActionPill(icon: Icons.search, label: 'Search', onTap: onSearch),
          ),
        ],
      ),
    );
  }
}

class _ActionPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  const _ActionPill({required this.icon, required this.label, this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.actionPill.withValues(alpha: 0.1),
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Column(
            children: [
              Icon(icon, color: AppColors.actionPill, size: 20),
              const SizedBox(height: 4),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: AppColors.actionPill, fontSize: 11, fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
