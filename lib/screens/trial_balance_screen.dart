import 'package:flutter/material.dart';
import '../models/financial_year_option.dart';
import '../models/trial_balance.dart';
import '../models/trial_balance_row.dart';
import '../services/http_trial_balance_repository.dart';
import '../services/pdf_export_service.dart';
import '../services/trial_balance_repository.dart';
import '../theme/app_colors.dart';
import '../utils/financial_year.dart';
import '../utils/indian_number_format.dart';
import '../widgets/connection_error_dialog.dart';
import '../widgets/export_pdf_button.dart';
import '../widgets/period_picker_pill.dart';
import '../widgets/wheel_date_range_picker.dart';

String _formatPeriodDate(DateTime date) {
  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  final day = date.day.toString().padLeft(2, '0');
  final year = (date.year % 100).toString().padLeft(2, '0');
  return '$day-${months[date.month - 1]}-$year';
}

/// Company-wide trial balance for the selected financial year — every
/// voucher entry across every account, one row per entry (never both a
/// debit and a credit on the same row), with grand totals at the bottom.
/// See
/// api_sqlserver/trial_balance.php.
class TrialBalanceScreen extends StatefulWidget {
  final String companyCode;
  final String companyName;
  final FinancialYearOption financialYear;
  final TrialBalanceRepository? repository;

  /// Non-null only for an Agent device (see MainMenuScreen) — restricts
  /// the trial balance to accounts with AgentID = this value.
  final int? agentAccountId;

  const TrialBalanceScreen({
    super.key,
    required this.companyCode,
    required this.companyName,
    required this.financialYear,
    this.repository,
    this.agentAccountId,
  });

  @override
  State<TrialBalanceScreen> createState() => _TrialBalanceScreenState();
}

class _TrialBalanceScreenState extends State<TrialBalanceScreen> {
  late final TrialBalanceRepository _repository = widget.repository ?? HttpTrialBalanceRepository();
  late DateTimeRange _period;
  late Future<TrialBalance> _trialBalanceFuture;
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void initState() {
    super.initState();
    _period = defaultPeriodFor(widget.financialYear);
    _trialBalanceFuture = _fetchTrialBalance();
    _watchForErrors(_trialBalanceFuture);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _watchForErrors(Future<TrialBalance> future) {
    future.then((_) {}, onError: (Object error) {
      if (!mounted) return;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) showConnectionErrorDialog(context, error);
      });
    });
  }

  Future<TrialBalance> _fetchTrialBalance() {
    return _repository.fetchTrialBalance(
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
      _trialBalanceFuture = _fetchTrialBalance();
    });
    _watchForErrors(_trialBalanceFuture);
  }

  Future<void> _exportPdf(TrialBalance trialBalance) {
    return PdfExportService().exportTrialBalanceAndOpen(
      context,
      trialBalance,
      firmName: widget.companyName,
      periodFrom: _period.start,
      periodTo: _period.end,
    );
  }

  List<TrialBalanceRow> _filtered(List<TrialBalanceRow> rows) {
    if (_query.isEmpty) return rows;
    final q = _query.toLowerCase();
    return rows.where((r) => r.accountName.toLowerCase().contains(q)).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.rowStripe,
      body: SafeArea(
        child: FutureBuilder<TrialBalance>(
          future: _trialBalanceFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return Column(
                children: [
                  _TrialHeaderCard(companyName: widget.companyName, period: _period, onEditPeriod: _pickPeriod),
                  const Expanded(child: Center(child: CircularProgressIndicator())),
                ],
              );
            }
            if (snapshot.hasError) {
              return Column(
                children: [
                  _TrialHeaderCard(companyName: widget.companyName, period: _period, onEditPeriod: _pickPeriod),
                  Expanded(
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          'Could not load trial balance.\n${snapshot.error}',
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: Colors.black54),
                        ),
                      ),
                    ),
                  ),
                ],
              );
            }

            final trialBalance = snapshot.data!;
            final filtered = _filtered(trialBalance.rows);

            return Stack(
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _TrialHeaderCard(companyName: widget.companyName, period: _period, onEditPeriod: _pickPeriod),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: ExportPdfButton(onPressed: () => _exportPdf(trialBalance)),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
                      child: TextField(
                        controller: _searchController,
                        onChanged: (value) => setState(() => _query = value),
                        decoration: InputDecoration(
                          hintText: 'Search accounts...',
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
                    const _TrialTableHeader(),
                    const Divider(height: 1),
                    Expanded(
                      child: filtered.isEmpty
                          ? Center(
                              child: Text('No matching accounts', style: TextStyle(color: Colors.grey.shade600)),
                            )
                          : ListView.builder(
                              padding: const EdgeInsets.only(bottom: 90),
                              itemCount: filtered.length,
                              itemBuilder: (context, index) => _TrialRow(row: filtered[index], isStriped: index.isOdd),
                            ),
                    ),
                  ],
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: _GrandTotalBar(totalDebit: trialBalance.totalDebit, totalCredit: trialBalance.totalCredit),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _TrialHeaderCard extends StatelessWidget {
  final String companyName;
  final DateTimeRange period;
  final VoidCallback onEditPeriod;

  const _TrialHeaderCard({
    required this.companyName,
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
                const Expanded(
                  child: Text(
                    'Trial Balance',
                    style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.only(left: 40),
              child: Text(
                companyName,
                style: TextStyle(color: Colors.white.withValues(alpha: 0.7), fontSize: 12),
              ),
            ),
            const SizedBox(height: 14),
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

class _TrialTableHeader extends StatelessWidget {
  const _TrialTableHeader();

  @override
  Widget build(BuildContext context) {
    const style = TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Colors.black54, letterSpacing: 0.4);
    return const Padding(
      padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          Expanded(flex: 4, child: Text('ACCOUNT', style: style)),
          Expanded(flex: 2, child: Text('DEBIT', style: style, textAlign: TextAlign.right)),
          Expanded(flex: 2, child: Text('CREDIT', style: style, textAlign: TextAlign.right)),
        ],
      ),
    );
  }
}

class _TrialRow extends StatelessWidget {
  final TrialBalanceRow row;
  final bool isStriped;

  const _TrialRow({required this.row, required this.isStriped});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: isStriped ? AppColors.rowStripe : Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 4,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  row.accountName,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Colors.black87),
                ),
                if (row.station.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    row.station,
                    style: TextStyle(fontSize: 10.5, color: Colors.grey.shade600),
                  ),
                ],
              ],
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              row.debit == 0 ? '' : formatIndianAmount(row.debit),
              textAlign: TextAlign.right,
              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColors.debit),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              row.credit == 0 ? '' : formatIndianAmount(row.credit),
              textAlign: TextAlign.right,
              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColors.credit),
            ),
          ),
        ],
      ),
    );
  }
}

class _GrandTotalBar extends StatelessWidget {
  final double totalDebit;
  final double totalCredit;

  const _GrandTotalBar({required this.totalDebit, required this.totalCredit});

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
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'GRAND TOTAL',
                style: TextStyle(color: Colors.white.withValues(alpha: 0.6), fontSize: 10, letterSpacing: 0.5),
              ),
              const SizedBox(height: 8),
              Text('Debit', style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 11)),
              const SizedBox(height: 2),
              Text(
                formatIndianAmount(totalDebit),
                style: const TextStyle(color: AppColors.balanceOrange, fontSize: 17, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              Text('Credit', style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 11)),
              const SizedBox(height: 2),
              Text(
                formatIndianAmount(totalCredit),
                style: const TextStyle(color: AppColors.balanceOrange, fontSize: 17, fontWeight: FontWeight.bold),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
