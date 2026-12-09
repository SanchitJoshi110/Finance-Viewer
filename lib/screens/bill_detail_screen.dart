import 'package:flutter/material.dart';
import '../models/bill_detail_item.dart';
import '../services/bill_detail_repository.dart';
import '../services/credit_note_detail_repository.dart';
import '../services/credit_note_print_repository.dart';
import '../services/device_activation_store.dart';
import '../services/http_bill_detail_repository.dart';
import '../services/http_credit_note_detail_repository.dart';
import '../services/http_credit_note_print_repository.dart';
import '../services/http_invoice_print_repository.dart';
import '../services/invoice_print_repository.dart';
import '../services/pdf_export_service.dart';
import '../theme/app_colors.dart';
import '../utils/indian_number_format.dart';
import '../widgets/connection_error_dialog.dart';
import '../widgets/export_pdf_button.dart';

String _formatQnty(double qnty) {
  return qnty == qnty.roundToDouble() ? qnty.toStringAsFixed(0) : qnty.toStringAsFixed(2);
}

String _formatShortDate(DateTime date) {
  final day = date.day.toString().padLeft(2, '0');
  final month = date.month.toString().padLeft(2, '0');
  return '$day/$month/${date.year}';
}

/// Line items of one bill, opened from InvoicesScreen — BillDetailInfo
/// (per-year suffixed), see api_sqlserver/bill_detail.php.
///
/// Also reused, unchanged in layout, for Credit Notes (see InvoicesScreen.
/// isCreditNote): pass `scnoteId` instead of `billId` and this fetches
/// from BillDetailInfo filtered by SCNOTEID instead of BillID (see
/// api_sqlserver/credit_note_detail.php) — same table, same row shape,
/// credit note items just live alongside ordinary bill items. PDF export
/// in that mode reproduces the desktop's own CREDIT NOTE layout instead
/// of the TAX INVOICE one (see CreditNotePdfBuilder).
class BillDetailScreen extends StatefulWidget {
  final int? billId;
  final int? scnoteId;
  final String billNo;
  final DateTime date;
  final String partyName;
  final String station;
  final String companyCode;
  final String financialYearSuffix;
  final BillDetailRepository? repository;
  final InvoicePrintRepository? invoicePrintRepository;
  final CreditNoteDetailRepository? creditNoteRepository;
  final CreditNotePrintRepository? creditNotePrintRepository;

  const BillDetailScreen({
    super.key,
    required this.billId,
    required this.billNo,
    required this.date,
    required this.partyName,
    required this.station,
    required this.companyCode,
    required this.financialYearSuffix,
    this.scnoteId,
    this.repository,
    this.invoicePrintRepository,
    this.creditNoteRepository,
    this.creditNotePrintRepository,
  }) : assert(billId != null || scnoteId != null, 'One of billId/scnoteId is required');

  bool get isCreditNote => scnoteId != null;

  @override
  State<BillDetailScreen> createState() => _BillDetailScreenState();
}

class _BillDetailScreenState extends State<BillDetailScreen> {
  late final BillDetailRepository _repository = widget.repository ?? HttpBillDetailRepository();
  late final InvoicePrintRepository _invoicePrintRepository =
      widget.invoicePrintRepository ?? HttpInvoicePrintRepository();
  late final CreditNoteDetailRepository _creditNoteRepository =
      widget.creditNoteRepository ?? HttpCreditNoteDetailRepository();
  late final CreditNotePrintRepository _creditNotePrintRepository =
      widget.creditNotePrintRepository ?? HttpCreditNotePrintRepository();
  late Future<List<BillDetailItem>> _itemsFuture;

  @override
  void initState() {
    super.initState();
    _itemsFuture = _fetchItems();
    _itemsFuture.then((_) {}, onError: (Object error) {
      if (!mounted) return;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) showConnectionErrorDialog(context, error);
      });
    });
  }

  Future<List<BillDetailItem>> _fetchItems() {
    if (widget.isCreditNote) {
      return _creditNoteRepository.fetchCreditNoteDetail(
        financialYearSuffix: widget.financialYearSuffix,
        databaseName: widget.companyCode,
        scnoteId: widget.scnoteId!,
      );
    }
    return _repository.fetchBillDetail(
      financialYearSuffix: widget.financialYearSuffix,
      databaseName: widget.companyCode,
      billId: widget.billId!,
    );
  }

  Future<void> _exportPdf() async {
    try {
      if (widget.isCreditNote) {
        final data = await _creditNotePrintRepository.fetchCreditNotePrintData(
          financialYearSuffix: widget.financialYearSuffix,
          databaseName: widget.companyCode,
          scnoteId: widget.scnoteId!,
        );
        if (!mounted) return;
        await PdfExportService().exportCreditNoteAndOpen(context, data);
        return;
      }
      final data = await _invoicePrintRepository.fetchInvoicePrintData(
        financialYearSuffix: widget.financialYearSuffix,
        databaseName: widget.companyCode,
        billId: widget.billId!,
      );
      if (!mounted) return;
      await PdfExportService().exportInvoiceAndOpen(context, data);
    } catch (error) {
      if (mounted) {
        final kind = widget.isCreditNote ? 'credit note' : 'invoice';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not load $kind for export: $error')),
        );
      }
    }
  }

  String get _appBarTitle => widget.isCreditNote ? 'Credit Note Detail' : 'Bill Detail';

  Widget _buildTopInfo() {
    return _BillTopInfo(
      documentLabel: widget.isCreditNote ? 'SCN No.' : 'Bill No.',
      billNo: widget.billNo,
      date: widget.date,
      partyName: widget.partyName,
      station: widget.station,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.rowStripe,
      appBar: AppBar(
        title: Text(_appBarTitle),
        centerTitle: false,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Container(
              width: 36,
              height: 36,
              decoration: const BoxDecoration(color: AppColors.brandRed, shape: BoxShape.circle),
              alignment: Alignment.center,
              child: const Text(
                'M',
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
              ),
            ),
          ),
        ],
      ),
      body: FutureBuilder<List<BillDetailItem>>(
        future: _itemsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Column(
              children: [
                _buildTopInfo(),
                const Expanded(child: Center(child: CircularProgressIndicator())),
              ],
            );
          }
          if (snapshot.hasError) {
            return Column(
              children: [
                _buildTopInfo(),
                Expanded(
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        'Could not load bill detail.\n${snapshot.error}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.black54),
                      ),
                    ),
                  ),
                ),
              ],
            );
          }

          final items = snapshot.data ?? const [];
          final total = items.fold<double>(0, (sum, i) => sum + i.amount);

          return Stack(
            children: [
              ListView(
                padding: const EdgeInsets.fromLTRB(0, 0, 0, 90),
                children: [
                  _buildTopInfo(),
                  _LineItemsHeader(
                    itemCount: items.length,
                    // PDF export (both invoice and credit note) is an
                    // Agent-only feature — DeviceActivationStore.isAgent
                    // is the same global "is this device an Agent" flag
                    // MainMenuScreen already reads, refreshed on every
                    // SplashScreen re-check.
                    onExportPdf: DeviceActivationStore.instance.isAgent ? _exportPdf : null,
                  ),
                  if (items.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(24),
                      child: Center(
                        child: Text('No items on this bill', style: TextStyle(color: Colors.grey.shade600)),
                      ),
                    )
                  else
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Column(
                        children: [
                          for (var i = 0; i < items.length; i++) ...[
                            if (i > 0) const SizedBox(height: 10),
                            _ItemCard(item: items[i]),
                          ],
                        ],
                      ),
                    ),
                ],
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: _TotalBar(itemCount: items.length, total: total),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _BillTopInfo extends StatelessWidget {
  final String documentLabel;
  final String billNo;
  final DateTime date;
  final String partyName;
  final String station;

  const _BillTopInfo({
    required this.documentLabel,
    required this.billNo,
    required this.date,
    required this.partyName,
    required this.station,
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
                Text(
                  documentLabel.toUpperCase(),
                  style: TextStyle(color: Colors.white.withValues(alpha: 0.5), fontSize: 9, letterSpacing: 0.5),
                ),
                const Spacer(),
                Text(
                  'DATE',
                  style: TextStyle(color: Colors.white.withValues(alpha: 0.5), fontSize: 9, letterSpacing: 0.5),
                ),
              ],
            ),
            const SizedBox(height: 3),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Text(
                    billNo,
                    style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    _formatShortDate(date),
                    style: const TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            const Divider(color: Colors.white24, height: 1),
            const SizedBox(height: 12),
            Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(9),
                  ),
                  alignment: Alignment.center,
                  child: const Icon(Icons.badge_outlined, color: Colors.white, size: 17),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        partyName,
                        style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold),
                      ),
                      if (station.isNotEmpty) ...[
                        const SizedBox(height: 3),
                        Row(
                          children: [
                            Icon(Icons.location_on_outlined, size: 13, color: Colors.white.withValues(alpha: 0.6)),
                            const SizedBox(width: 3),
                            Text(
                              station,
                              style: TextStyle(color: Colors.white.withValues(alpha: 0.7), fontSize: 12),
                            ),
                          ],
                        ),
                      ],
                    ],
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

class _LineItemsHeader extends StatelessWidget {
  final int itemCount;
  final VoidCallback? onExportPdf;

  const _LineItemsHeader({required this.itemCount, required this.onExportPdf});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Flexible(
            child: Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 6,
              runSpacing: 4,
              children: [
                Text(
                  'Line Items',
                  style: TextStyle(color: Colors.grey.shade700, fontSize: 13, fontWeight: FontWeight.w700),
                ),
                Text(
                  '($itemCount)',
                  style: TextStyle(color: Colors.grey.shade500, fontSize: 13, fontWeight: FontWeight.w600),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.dateBlue.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    'VERIFIED',
                    style: TextStyle(color: AppColors.dateBlue, fontSize: 9.5, fontWeight: FontWeight.w700, letterSpacing: 0.3),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          ExportPdfButton(onPressed: onExportPdf),
        ],
      ),
    );
  }
}

class _ItemCard extends StatelessWidget {
  final BillDetailItem item;

  const _ItemCard({required this.item});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: AppColors.dateBlue.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(7),
                ),
                alignment: Alignment.center,
                child: Text(
                  item.srNo.toString().padLeft(2, '0'),
                  style: const TextStyle(color: AppColors.headerBackground, fontSize: 11, fontWeight: FontWeight.w700),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  item.description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.black87, fontWeight: FontWeight.bold, fontSize: 14),
                ),
              ),
            ],
          ),
          if (item.hsnCode.isNotEmpty) ...[
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.only(left: 34),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  'HSN: ${item.hsnCode}',
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 10.5, fontWeight: FontWeight.w600),
                ),
              ),
            ),
          ],
          const SizedBox(height: 12),
          const Divider(height: 1),
          const SizedBox(height: 10),
          Row(
            children: [
              _statPair('QTY', '${_formatQnty(item.qnty)} ${item.unit}'.trim()),
              _statPair('BASIC', formatIndianAmount(item.basicRate), color: AppColors.dateBlue),
              _statPair('DISC 1', '${item.discPer1.toStringAsFixed(0)}%', color: AppColors.credit),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _statPair('RATE', formatIndianAmount(item.rate), color: AppColors.dateBlue),
              _statPair('GST', '${item.gstPer.toStringAsFixed(0)}%'),
              _statPair('DISC 2', '${item.discPer2.toStringAsFixed(0)}%', color: AppColors.credit),
            ],
          ),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerRight,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  'AMOUNT',
                  style: TextStyle(color: Colors.grey.shade500, fontSize: 9.5, fontWeight: FontWeight.w600, letterSpacing: 0.3),
                ),
                const SizedBox(height: 2),
                Text(
                  '₹${formatIndianAmount(item.amount)}',
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: AppColors.dateBlue),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _statPair(String label, String value, {Color color = Colors.black87}) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(color: Colors.grey.shade500, fontSize: 9.5, fontWeight: FontWeight.w600, letterSpacing: 0.3),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: TextStyle(color: color, fontSize: 13, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}

class _TotalBar extends StatelessWidget {
  final int itemCount;
  final double total;

  const _TotalBar({required this.itemCount, required this.total});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        child: Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: AppColors.headerBackground,
            borderRadius: BorderRadius.circular(18),
            boxShadow: [
              BoxShadow(color: Colors.black.withValues(alpha: 0.25), blurRadius: 16, offset: const Offset(0, 6)),
            ],
          ),
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'TOTAL ITEMS',
                    style: TextStyle(color: Colors.white.withValues(alpha: 0.6), fontSize: 10, letterSpacing: 0.5),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '$itemCount',
                    style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    'TOTAL (INR)',
                    style: TextStyle(color: Colors.white.withValues(alpha: 0.6), fontSize: 10, letterSpacing: 0.5),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    formatIndianAmount(total),
                    style: const TextStyle(color: AppColors.balanceOrange, fontSize: 22, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
