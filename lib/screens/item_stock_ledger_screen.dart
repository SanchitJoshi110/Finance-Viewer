import 'package:flutter/material.dart';
import '../models/financial_year_option.dart';
import '../models/item_ledger_entry.dart';
import '../models/item_stock_ledger.dart';
import '../services/http_item_ledger_repository.dart';
import '../services/item_ledger_repository.dart';
import '../services/pdf_export_service.dart';
import '../theme/app_colors.dart';
import '../utils/financial_year.dart';
import '../widgets/connection_error_dialog.dart';
import '../widgets/export_pdf_button.dart';
import '../widgets/period_picker_pill.dart';
import '../widgets/wheel_date_range_picker.dart';

/// Unsigned — for a single entry's Receive/Issue amount, where direction is
/// already shown by color rather than a sign.
String _formatQuantity(double quantity) {
  return quantity == quantity.roundToDouble() ? quantity.abs().toStringAsFixed(0) : quantity.abs().toStringAsFixed(2);
}

/// Signed — for a running balance (Receive minus Issue), which can
/// legitimately go negative (more issued than ever received) and must
/// show that rather than always displaying as positive.
String _formatBalance(double balance) {
  return balance == balance.roundToDouble() ? balance.toStringAsFixed(0) : balance.toStringAsFixed(2);
}

const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

String _formatFullDate(DateTime date) {
  final day = date.day.toString().padLeft(2, '0');
  return '$day ${_months[date.month - 1]} ${date.year}';
}

/// Stock movement history for one item, opened from StockScreen —
/// BillDetailInfo (per-year suffixed), filtered by ItemID, see
/// api_sqlserver/item_ledger.php.
class ItemStockLedgerScreen extends StatefulWidget {
  final int itemId;
  final String itemName;
  final String itemCode;
  final String companyCode;
  final String companyName;
  final FinancialYearOption financialYear;
  final ItemLedgerRepository? repository;

  const ItemStockLedgerScreen({
    super.key,
    required this.itemId,
    required this.itemName,
    required this.itemCode,
    required this.companyCode,
    required this.companyName,
    required this.financialYear,
    this.repository,
  });

  @override
  State<ItemStockLedgerScreen> createState() => _ItemStockLedgerScreenState();
}

class _ItemStockLedgerScreenState extends State<ItemStockLedgerScreen> {
  late final ItemLedgerRepository _repository = widget.repository ?? HttpItemLedgerRepository();
  late DateTimeRange _period;
  late Future<ItemStockLedger> _ledgerFuture;

  @override
  void initState() {
    super.initState();
    _period = defaultShortPeriodFor(widget.financialYear, daysBack: 7);
    _ledgerFuture = _fetchLedger();
    _watchForErrors(_ledgerFuture);
  }

  void _watchForErrors(Future<ItemStockLedger> future) {
    future.then((_) {}, onError: (Object error) {
      if (!mounted) return;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) showConnectionErrorDialog(context, error);
      });
    });
  }

  Future<ItemStockLedger> _fetchLedger() {
    return _repository.fetchItemLedger(
      itemId: widget.itemId,
      financialYearSuffix: widget.financialYear.tableSuffix,
      databaseName: widget.companyCode,
      from: _period.start,
      to: _period.end,
    );
  }

  Future<void> _pickPeriod() async {
    final picked = await showWheelDateRangePicker(
      context: context,
      firstDate: widget.financialYear.dtFrom,
      lastDate: widget.financialYear.dtTo,
      initialDateRange: _period,
    );
    if (picked == null) return;

    setState(() {
      _period = picked;
      _ledgerFuture = _fetchLedger();
    });
    _watchForErrors(_ledgerFuture);
  }

  Future<void> _exportPdf(ItemStockLedger ledger) {
    return PdfExportService().exportItemLedgerAndOpen(
      context,
      ledger,
      itemName: widget.itemName,
      itemCode: widget.itemCode,
      firmName: widget.companyName,
      periodFrom: _period.start,
      periodTo: _period.end,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.rowStripe,
      body: SafeArea(
        child: FutureBuilder<ItemStockLedger>(
          future: _ledgerFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return Column(
                children: [
                  _ItemHeaderCard(itemName: widget.itemName, itemCode: widget.itemCode, period: _period, onEditPeriod: _pickPeriod),
                  const Expanded(child: Center(child: CircularProgressIndicator())),
                ],
              );
            }
            if (snapshot.hasError) {
              return Column(
                children: [
                  _ItemHeaderCard(itemName: widget.itemName, itemCode: widget.itemCode, period: _period, onEditPeriod: _pickPeriod),
                  Expanded(
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          'Could not load stock ledger.\n${snapshot.error}',
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: Colors.black54),
                        ),
                      ),
                    ),
                  ),
                ],
              );
            }

            final ledger = snapshot.data!;

            return ListView(
              padding: EdgeInsets.zero,
              children: [
                _ItemHeaderCard(
                  itemName: widget.itemName,
                  itemCode: widget.itemCode,
                  period: _period,
                  onEditPeriod: _pickPeriod,
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: ExportPdfButton(onPressed: () => _exportPdf(ledger)),
                  ),
                ),
                const SizedBox(height: 12),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: _OpeningBalanceCard(balance: ledger.openingBalance, date: ledger.openingDate),
                ),
                const SizedBox(height: 10),
                if (ledger.entries.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(24),
                    child: Center(
                      child: Text('No stock movement in this period', style: TextStyle(color: Colors.grey.shade600)),
                    ),
                  )
                else
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    child: Column(
                      children: [
                        for (final entry in ledger.entries) ...[
                          _LedgerEntryCard(entry: entry),
                          const SizedBox(height: 10),
                        ],
                      ],
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _ItemHeaderCard extends StatelessWidget {
  final String itemName;
  final String itemCode;
  final DateTimeRange period;
  final VoidCallback onEditPeriod;

  const _ItemHeaderCard({
    required this.itemName,
    required this.itemCode,
    required this.period,
    required this.onEditPeriod,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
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
              children: [
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.arrow_back, color: Colors.white),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    itemName,
                    style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
            if (itemCode.isNotEmpty) ...[
              const SizedBox(height: 4),
              Padding(
                padding: const EdgeInsets.only(left: 40),
                child: Text(
                  'ITEM CODE: $itemCode',
                  style: TextStyle(color: Colors.white.withValues(alpha: 0.6), fontSize: 11, fontWeight: FontWeight.w600),
                ),
              ),
            ],
            const SizedBox(height: 14),
            PeriodPickerPill(
              label: '${_formatFullDate(period.start)} - ${_formatFullDate(period.end)}',
              onTap: onEditPeriod,
            ),
          ],
        ),
      ),
    );
  }
}

class _OpeningBalanceCard extends StatelessWidget {
  final double balance;
  final DateTime date;

  const _OpeningBalanceCard({required this.balance, required this.date});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.dateBlue.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: AppColors.dateBlue.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            alignment: Alignment.center,
            child: const Icon(Icons.inventory_2_outlined, color: AppColors.dateBlue, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Opening Balance',
                  style: TextStyle(color: Colors.black87, fontSize: 14, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 2),
                Text(
                  _formatFullDate(date),
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 11.5),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                _formatBalance(balance),
                style: const TextStyle(color: Colors.black87, fontSize: 17, fontWeight: FontWeight.bold),
              ),
              Text(
                'Qty',
                style: TextStyle(color: Colors.grey.shade500, fontSize: 10),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _LedgerEntryCard extends StatelessWidget {
  final ItemLedgerEntry entry;

  const _LedgerEntryCard({required this.entry});

  @override
  Widget build(BuildContext context) {
    final isReceive = entry.quantity >= 0;
    final quantityColor = isReceive ? AppColors.debit : AppColors.credit;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _formatFullDate(entry.date),
                  style: TextStyle(color: Colors.grey.shade500, fontSize: 11),
                ),
                const SizedBox(height: 3),
                Text(
                  entry.narration,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: AppColors.headerBackground, fontSize: 13.5, fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                _formatQuantity(entry.quantity),
                style: TextStyle(color: quantityColor, fontSize: 15, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 3),
              Text(
                'Bal: ${_formatBalance(entry.balance)}',
                style: TextStyle(color: Colors.grey.shade500, fontSize: 11),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
