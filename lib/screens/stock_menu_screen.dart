import 'package:flutter/material.dart';
import '../models/financial_year_option.dart';
import '../theme/app_colors.dart';
import 'closing_stock_screen.dart';
import 'stock_screen.dart';

/// Submenu shown when "Stock" is tapped on MainMenuScreen — lets the user
/// choose between browsing the item catalog (StockScreen, which leads to
/// ItemStockLedgerScreen) or viewing current balances across all items
/// (ClosingStockScreen).
class StockMenuScreen extends StatelessWidget {
  final String companyCode;
  final String companyName;
  final FinancialYearOption financialYear;

  const StockMenuScreen({
    super.key,
    required this.companyCode,
    required this.companyName,
    required this.financialYear,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Stock'),
        centerTitle: false,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _StockMenuTile(
            icon: Icons.history,
            iconBackground: AppColors.headerBackground,
            title: 'Stock Ledger',
            subtitle: 'View transaction history',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (context) => StockScreen(
                  companyCode: companyCode,
                  companyName: companyName,
                  financialYear: financialYear,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          _StockMenuTile(
            icon: Icons.inventory_2_outlined,
            iconBackground: AppColors.debit,
            title: 'Closing Stock',
            subtitle: 'Current inventory levels',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (context) => ClosingStockScreen(
                  companyCode: companyCode,
                  companyName: companyName,
                  financialYear: financialYear,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StockMenuTile extends StatelessWidget {
  final IconData icon;
  final Color iconBackground;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _StockMenuTile({
    required this.icon,
    required this.iconBackground,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.dateBlue.withValues(alpha: 0.06),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(color: iconBackground, borderRadius: BorderRadius.circular(12)),
                alignment: Alignment.center,
                child: Icon(icon, color: Colors.white, size: 22),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.black87),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(fontSize: 12, color: AppColors.dateBlue),
                    ),
                  ],
                ),
              ),
              Container(
                width: 32,
                height: 32,
                decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                alignment: Alignment.center,
                child: Icon(Icons.chevron_right, color: Colors.grey.shade500, size: 20),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
