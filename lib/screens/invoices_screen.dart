import 'package:flutter/material.dart';
import '../models/financial_year_option.dart';
import '../models/invoice.dart';
import '../services/http_credit_note_repository.dart';
import '../services/http_invoice_repository.dart';
import '../services/invoice_repository.dart';
import '../theme/app_colors.dart';
import '../utils/financial_year.dart';
import '../utils/indian_number_format.dart';
import '../widgets/connection_error_dialog.dart';
import '../widgets/period_picker_pill.dart';
import '../widgets/wheel_date_range_picker.dart';
import 'bill_detail_screen.dart';

String _formatPeriodDate(DateTime date) {
  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  final day = date.day.toString().padLeft(2, '0');
  final year = (date.year % 100).toString().padLeft(2, '0');
  return '$day-${months[date.month - 1]}-$year';
}

String _formatShortDate(DateTime date) {
  final day = date.day.toString().padLeft(2, '0');
  final month = date.month.toString().padLeft(2, '0');
  return '$day/$month/${date.year}';
}

/// Company-wide bill register for the selected financial year — every
/// invoice raised by this firm, across all parties (see
/// api_sqlserver/bills.php, BillMainInfo joined with SeriesMaster and
/// AccountMaster). The dark header behaves as master-detail: it shows
/// whichever invoice was last tapped (falling back to the firm's own name)
/// rather than a live per-account ledger balance.
///
/// Also reused, unchanged in layout, for Credit Notes (`isCreditNote:
/// true`, with a repository backed by SCNMainInfo — see
/// api_sqlserver/credit_notes.php and HttpCreditNoteRepository) — a
/// credit note's SCNOTEID travels as Invoice.billId and is threaded into
/// BillDetailScreen as its `scnoteId`.
class InvoicesScreen extends StatefulWidget {
  final String companyCode;
  final String companyName;
  final FinancialYearOption financialYear;
  final InvoiceRepository? repository;
  final bool isCreditNote;

  /// Non-null only for an Agent device (see MainMenuScreen) — restricts
  /// the bill register to invoices whose account has AgentID = this
  /// value.
  final int? agentAccountId;

  const InvoicesScreen({
    super.key,
    required this.companyCode,
    required this.companyName,
    required this.financialYear,
    this.repository,
    this.isCreditNote = false,
    this.agentAccountId,
  });

  @override
  State<InvoicesScreen> createState() => _InvoicesScreenState();
}

class _InvoicesScreenState extends State<InvoicesScreen> {
  late final InvoiceRepository _repository =
      widget.repository ?? (widget.isCreditNote ? HttpCreditNoteRepository() : HttpInvoiceRepository());

  String get _documentLabel => widget.isCreditNote ? 'Credit Note' : 'Invoice';

  late DateTimeRange _period;
  late Future<List<Invoice>> _invoicesFuture;
  final _selectedBillNos = <String>{};
  Invoice? _selectedDetail;
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void initState() {
    super.initState();
    _period = defaultShortPeriodFor(widget.financialYear);
    _invoicesFuture = _fetchInvoices();
    _watchForErrors(_invoicesFuture);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _watchForErrors(Future<List<Invoice>> future) {
    future.then((_) {}, onError: (Object error) {
      if (!mounted) return;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) showConnectionErrorDialog(context, error);
      });
    });
  }

  Future<List<Invoice>> _fetchInvoices() {
    return _repository.fetchInvoices(
      financialYearSuffix: widget.financialYear.tableSuffix,
      databaseName: widget.companyCode,
      from: _period.start,
      to: _period.end,
      agentAccountId: widget.agentAccountId,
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
      _invoicesFuture = _fetchInvoices();
    });
    _watchForErrors(_invoicesFuture);
  }

  void _toggleSelected(Invoice invoice) {
    setState(() {
      _selectedDetail = invoice;
      if (!_selectedBillNos.remove(invoice.billNo)) {
        _selectedBillNos.add(invoice.billNo);
      }
    });
  }

  void _openBillDetail(Invoice invoice) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => BillDetailScreen(
          billId: widget.isCreditNote ? null : invoice.billId,
          scnoteId: widget.isCreditNote ? invoice.billId : null,
          billNo: invoice.billNo,
          date: invoice.date,
          partyName: invoice.partyName,
          station: invoice.station,
          companyCode: widget.companyCode,
          financialYearSuffix: widget.financialYear.tableSuffix,
        ),
      ),
    );
  }

  Widget _buildHeaderCard() {
    return _LedgerHeaderCard(
      companyName: widget.companyName,
      documentLabel: _documentLabel,
      detail: _selectedDetail,
      period: _period,
      onEditPeriod: _pickPeriod,
    );
  }

  List<Invoice> _filtered(List<Invoice> invoices) {
    if (_query.isEmpty) return invoices;
    final q = _query.toLowerCase();
    return invoices
        .where((i) => i.billNo.toLowerCase().contains(q) || i.partyName.toLowerCase().contains(q))
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isCreditNote ? 'Credit Notes' : 'Invoices'),
        centerTitle: false,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: CircleAvatar(
              radius: 16,
              backgroundColor: AppColors.brandRed.withValues(alpha: 0.12),
              child: const Icon(Icons.person, size: 18, color: AppColors.brandRed),
            ),
          ),
        ],
      ),
      body: FutureBuilder<List<Invoice>>(
        future: _invoicesFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Column(
              children: [
                _buildHeaderCard(),
                const Expanded(child: Center(child: CircularProgressIndicator())),
              ],
            );
          }
          if (snapshot.hasError) {
            return Column(
              children: [
                _buildHeaderCard(),
                Expanded(
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        'Could not load ${widget.isCreditNote ? 'credit notes' : 'invoices'}.\n${snapshot.error}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.black54),
                      ),
                    ),
                  ),
                ),
              ],
            );
          }

          final invoices = snapshot.data ?? const [];
          final filtered = _filtered(invoices);
          final selected = invoices.where((i) => _selectedBillNos.contains(i.billNo)).toList();
          final selectedTotal = selected.fold<double>(0, (sum, i) => sum + i.amount);

          return Stack(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildHeaderCard(),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                    child: TextField(
                      controller: _searchController,
                      onChanged: (value) => setState(() => _query = value),
                      decoration: InputDecoration(
                        hintText: widget.isCreditNote ? 'Search credit notes...' : 'Search invoices...',
                        hintStyle: TextStyle(color: Colors.grey.shade500, fontSize: 14),
                        prefixIcon: Icon(Icons.search, color: Colors.grey.shade500),
                        filled: true,
                        fillColor: Colors.grey.shade100,
                        contentPadding: const EdgeInsets.symmetric(vertical: 12),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: filtered.isEmpty
                        ? Center(
                            child: Text(
                              widget.isCreditNote ? 'No matching credit notes' : 'No matching invoices',
                              style: TextStyle(color: Colors.grey.shade600),
                            ),
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.fromLTRB(16, 4, 16, 90),
                            itemCount: filtered.length,
                            separatorBuilder: (context, index) => const SizedBox(height: 10),
                            itemBuilder: (context, index) {
                              final invoice = filtered[index];
                              return _InvoiceCard(
                                invoice: invoice,
                                selected: _selectedBillNos.contains(invoice.billNo),
                                onTap: () => _openBillDetail(invoice),
                                onLongPress: () => _toggleSelected(invoice),
                              );
                            },
                          ),
                  ),
                ],
              ),
              if (selected.isNotEmpty)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: _TotalSelectedBar(itemCount: selected.length, total: selectedTotal),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _LedgerHeaderCard extends StatelessWidget {
  final String companyName;
  final String documentLabel;
  final Invoice? detail;
  final DateTimeRange period;
  final VoidCallback onEditPeriod;

  const _LedgerHeaderCard({
    required this.companyName,
    required this.documentLabel,
    required this.detail,
    required this.period,
    required this.onEditPeriod,
  });

  @override
  Widget build(BuildContext context) {
    final title = detail?.partyName.isNotEmpty == true ? detail!.partyName : companyName;
    final subtitleParts = [
      if (detail?.address.isNotEmpty == true) detail!.address,
      if (detail?.station.isNotEmpty == true) detail!.station,
    ];
    final subtitle = subtitleParts.join(', ');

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
            Text(
              title,
              style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w600),
            ),
            if (subtitle.isNotEmpty) ...[
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: TextStyle(color: Colors.white.withValues(alpha: 0.7), fontSize: 11, height: 1.3),
              ),
            ],
            if (detail != null) ...[
              const SizedBox(height: 10),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    'Selected $documentLabel',
                    style: TextStyle(color: Colors.white.withValues(alpha: 0.6), fontSize: 11),
                  ),
                  const Spacer(),
                  Text(
                    formatIndianAmount(detail!.amount),
                    style: const TextStyle(color: AppColors.balanceOrange, fontSize: 19, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 10),
            PeriodPickerPill(
              label: '${_formatPeriodDate(period.start)} - ${_formatPeriodDate(period.end)}',
              onTap: onEditPeriod,
            ),
          ],
        ),
      ),
    );
  }
}

class _InvoiceCard extends StatelessWidget {
  final Invoice invoice;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  const _InvoiceCard({
    required this.invoice,
    required this.selected,
    required this.onTap,
    required this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.actionPill.withValues(alpha: 0.06) : Colors.white,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        onLongPress: onLongPress,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border(
              left: BorderSide(
                color: selected ? AppColors.actionPill : Colors.transparent,
                width: 3,
              ),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        Text(
                          invoice.billNo,
                          style: const TextStyle(color: Colors.black87, fontWeight: FontWeight.bold, fontSize: 14),
                        ),
                        Text(
                          ' • ${_formatShortDate(invoice.date)}',
                          style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  if (invoice.terms.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        invoice.terms.toUpperCase(),
                        style: TextStyle(color: Colors.grey.shade600, fontSize: 10, fontWeight: FontWeight.w700),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                invoice.partyName,
                style: const TextStyle(color: Colors.black87, fontWeight: FontWeight.w600, fontSize: 13.5),
              ),
              if (invoice.station.isNotEmpty) ...[
                const SizedBox(height: 4),
                Row(
                  children: [
                    Icon(Icons.location_on_outlined, size: 13, color: Colors.grey.shade500),
                    const SizedBox(width: 3),
                    Text(
                      invoice.station,
                      style: TextStyle(color: Colors.grey.shade600, fontSize: 11.5),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  if (invoice.series.isNotEmpty) _outlinedTag(invoice.series),
                  const Spacer(),
                  Text(
                    formatIndianAmount(invoice.amount),
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black87),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _outlinedTag(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.shade300),
        borderRadius: BorderRadius.circular(5),
      ),
      child: Text(
        label.toUpperCase(),
        style: TextStyle(color: Colors.grey.shade600, fontSize: 9.5, fontWeight: FontWeight.w600),
      ),
    );
  }
}

class _TotalSelectedBar extends StatelessWidget {
  final int itemCount;
  final double total;

  const _TotalSelectedBar({required this.itemCount, required this.total});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        child: Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: AppColors.summaryBackground,
            borderRadius: BorderRadius.circular(18),
            boxShadow: [
              BoxShadow(color: Colors.black.withValues(alpha: 0.25), blurRadius: 16, offset: const Offset(0, 6)),
            ],
          ),
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
          child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'TOTAL SELECTED',
                  style: TextStyle(color: Colors.white.withValues(alpha: 0.6), fontSize: 10, letterSpacing: 0.5),
                ),
                const SizedBox(height: 2),
                Text(
                  '$itemCount item(s)',
                  style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 12, fontWeight: FontWeight.w500),
                ),
              ],
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  formatIndianAmount(total),
                  style: const TextStyle(color: AppColors.balanceOrange, fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(width: 5),
                Text(
                  'INR',
                  style: TextStyle(color: Colors.white.withValues(alpha: 0.7), fontSize: 11, fontWeight: FontWeight.w600),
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
