import 'package:flutter/material.dart';
import '../models/account_statement.dart';
import '../models/financial_year_option.dart';
import '../services/http_statement_repository.dart';
import '../services/pdf_export_service.dart';
import '../services/statement_repository.dart';
import '../theme/app_colors.dart';
import '../widgets/account_header_card.dart';
import '../widgets/action_buttons_bar.dart';
import '../widgets/connection_error_dialog.dart';
import '../widgets/statement_table_header.dart';
import '../widgets/statement_row.dart';
import '../widgets/period_summary_card.dart';
import '../widgets/wheel_date_range_picker.dart';
import '../utils/financial_year.dart';
import '../utils/indian_number_format.dart';
import '../utils/responsive.dart';

class StatementScreen extends StatelessWidget {
  final StatementRepository? repository;
  final String companyCode;
  final String companyName;
  final String companyPanNo;
  final String companyGstNo;
  final int accountId;
  final FinancialYearOption financialYear;

  /// Non-null only for an Agent device (see MainMenuScreen) — carried
  /// from AccountSelectionScreen so statement.php can defensively reject
  /// a request for an account outside this device's AgentID scope, in
  /// addition to the account list already having been restricted there.
  final int? agentAccountId;

  // accountId/financialYear default here only for direct/standalone use
  // (e.g. quick manual testing); AccountSelectionScreen always passes the
  // real selected account and financial year explicitly.
  StatementScreen({
    super.key,
    this.repository,
    this.companyCode = 'WSML',
    this.companyName = '',
    this.companyPanNo = '',
    this.companyGstNo = '',
    this.accountId = 2314,
    FinancialYearOption? financialYear,
    this.agentAccountId,
  }) : financialYear = financialYear ??
            FinancialYearOption(
              id: 0,
              label: '2026-2027',
              dtFrom: DateTime(2026, 4, 1),
              dtTo: DateTime(2027, 3, 31),
              isDefault: true,
            );

  @override
  Widget build(BuildContext context) {
    // Testing phase: PHP HTTP API (api_sqlserver/) instead of the direct
    // mssql socket connection. To revert: use SqlServerStatementRepository
    // (lib/services/sql_server_statement_repository.dart, unchanged).
    return _StatementView(
      repository: repository ?? HttpStatementRepository(),
      companyCode: companyCode,
      companyName: companyName,
      companyPanNo: companyPanNo,
      companyGstNo: companyGstNo,
      accountId: accountId,
      financialYear: financialYear,
      agentAccountId: agentAccountId,
    );
  }
}

class _StatementView extends StatefulWidget {
  final StatementRepository repository;
  final String companyCode;
  final String companyName;
  final String companyPanNo;
  final String companyGstNo;
  final int accountId;
  final FinancialYearOption financialYear;
  final int? agentAccountId;

  const _StatementView({
    required this.repository,
    required this.companyCode,
    required this.companyName,
    required this.companyPanNo,
    required this.companyGstNo,
    required this.accountId,
    required this.financialYear,
    this.agentAccountId,
  });

  @override
  State<_StatementView> createState() => _StatementViewState();
}

class _StatementViewState extends State<_StatementView> {
  late final StatementRepository _repository = widget.repository;
  late DateTimeRange _period;
  late Future<AccountStatement> _statementFuture;
  bool _searchVisible = false;
  String _searchQuery = '';

  // Drives the floating "Closing Balance" bar: 1 = fully shown (top of the
  // list, real PeriodSummaryCard not visible yet), 0 = fully blended away
  // (scrolled all the way down, the real summary card is now visible in
  // its place) — see _updateBottomBarOpacity.
  final _scrollController = ScrollController();
  double _bottomBarOpacity = 1;

  // Roughly the height of PeriodSummaryCard — the floating bar fades out
  // over this last stretch of scrolling so it blends smoothly into the
  // real summary card instead of popping away abruptly.
  static const _fadeDistance = 140.0;

  @override
  void initState() {
    super.initState();
    _period = defaultPeriodFor(widget.financialYear);
    _statementFuture = _fetchStatement();
    _watchForErrors(_statementFuture);
    _scrollController.addListener(_updateBottomBarOpacity);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _updateBottomBarOpacity() {
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;
    final distanceFromBottom = position.maxScrollExtent - position.pixels;
    final opacity = distanceFromBottom.clamp(0.0, _fadeDistance) / _fadeDistance;
    if (opacity != _bottomBarOpacity) {
      setState(() => _bottomBarOpacity = opacity);
    }
  }

  // Fire-and-forget side watcher: shows the "No Internet Connection"
  // dialog on a fetch failure, without disturbing the future that the
  // FutureBuilder below awaits for its own error rendering.
  void _watchForErrors(Future<AccountStatement> future) {
    future.then((_) {}, onError: (Object error) {
      if (!mounted) return;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) showConnectionErrorDialog(context, error);
      });
    });
  }

  Future<AccountStatement> _fetchStatement() {
    return _repository.fetchStatement(
      accountId: widget.accountId,
      financialYearSuffix: widget.financialYear.tableSuffix,
      databaseName: widget.companyCode,
      from: _period.start,
      to: _period.end,
      agentAccountId: widget.agentAccountId,
    );
  }

  Future<void> _pickPeriod() async {
    // Bounded to the selected financial year — the underlying tables only
    // hold that year's data.
    final picked = await showWheelDateRangePicker(
      context: context,
      firstDate: widget.financialYear.dtFrom,
      lastDate: widget.financialYear.dtTo,
      initialDateRange: _period,
    );
    if (picked == null) return;

    setState(() {
      _period = picked;
      _statementFuture = _fetchStatement();
    });
    _watchForErrors(_statementFuture);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.rowStripe,
      appBar: AppBar(
        title: const Text('Statements'),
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
      body: FutureBuilder<AccountStatement>(
        future: _statementFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Could not load the statement.\n${snapshot.error}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.black54),
                ),
              ),
            );
          }

          final statement = snapshot.data!;
          final filteredEntries = _searchQuery.isEmpty
              ? statement.entries
              : statement.entries
                  .where((e) => e.particulars.toLowerCase().contains(_searchQuery.toLowerCase()))
                  .toList();

          return LayoutBuilder(
            builder: (context, constraints) {
              final hPad = responsiveHorizontalPadding(constraints.maxWidth);
              final showBalance = showsBalanceColumn(constraints.maxWidth);

              // Content/viewport height may have changed (new data, filter
              // toggled, etc.) — re-check right after this frame settles so
              // the bar's initial state is correct without needing a scroll.
              WidgetsBinding.instance.addPostFrameCallback((_) => _updateBottomBarOpacity());

              return Stack(
                children: [
                  SingleChildScrollView(
                    controller: _scrollController,
                    padding: EdgeInsets.zero,
                    // Forces the content to be at least as tall as the
                    // viewport, so spaceBetween below pushes
                    // PeriodSummaryCard all the way to the bottom of the
                    // screen when there are few entries, instead of it
                    // just trailing right after the last row. With enough
                    // entries to naturally exceed the viewport height,
                    // this has no effect — it just scrolls normally.
                    child: ConstrainedBox(
                      constraints: BoxConstraints(minHeight: constraints.maxHeight),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              AccountHeaderCard(
                                accountHolder: statement.accountHolder,
                                accountSubtitle: statement.accountSubtitle,
                                closingBalance: statement.closingBalance,
                                closingBalanceType: statement.closingBalanceType,
                                periodFrom: statement.periodFrom,
                                periodTo: statement.periodTo,
                                onEditPeriod: _pickPeriod,
                                horizontalPadding: hPad,
                              ),
                              ActionButtonsBar(
                                onFilters: _pickPeriod,
                                onExportPdf: () => _exportPdf(context, statement),
                                onSearch: () => setState(() => _searchVisible = !_searchVisible),
                                horizontalPadding: hPad,
                              ),
                              if (_searchVisible)
                                Padding(
                                  padding: EdgeInsets.fromLTRB(hPad, 0, hPad, 10),
                                  child: TextField(
                                    autofocus: true,
                                    onChanged: (value) => setState(() => _searchQuery = value),
                                    decoration: InputDecoration(
                                      hintText: 'Search particulars',
                                      isDense: true,
                                      prefixIcon: const Icon(Icons.search, size: 20),
                                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                                    ),
                                  ),
                                ),
                              StatementTableHeader(horizontalPadding: hPad, showBalanceColumn: showBalance),
                              const Divider(height: 1),
                              if (filteredEntries.isEmpty)
                                const Padding(
                                  padding: EdgeInsets.all(24),
                                  child: Center(child: Text('No matching entries')),
                                )
                              else
                                for (var i = 0; i < filteredEntries.length; i++)
                                  StatementRow(
                                    entry: filteredEntries[i],
                                    isStriped: i.isOdd,
                                    horizontalPadding: hPad,
                                    showBalanceColumn: showBalance,
                                  ),
                            ],
                          ),
                          PeriodSummaryCard(
                            transactionCount: statement.entries.length,
                            totalDebit: statement.totalDebit,
                            totalCredit: statement.totalCredit,
                            closingBalance: statement.closingBalance,
                            closingBalanceType: statement.closingBalanceType,
                            horizontalPadding: hPad,
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (_bottomBarOpacity > 0)
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      child: IgnorePointer(
                        ignoring: _bottomBarOpacity < 0.05,
                        child: Opacity(
                          opacity: _bottomBarOpacity,
                          child: _ClosingBalanceBar(
                            closingBalance: statement.closingBalance,
                            closingBalanceType: statement.closingBalanceType,
                            horizontalPadding: hPad,
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          );
        },
      ),
    );
  }

  Future<void> _exportPdf(BuildContext context, AccountStatement statement) {
    return PdfExportService().exportAndOpen(
      context,
      statement,
      firmName: widget.companyName,
      firmPanNo: widget.companyPanNo,
      firmGstNo: widget.companyGstNo,
    );
  }
}

/// Sleek floating bar showing just the closing balance, visible while
/// scrolled above the real PeriodSummaryCard and fading out (blending)
/// into it as the user scrolls down to reveal it.
class _ClosingBalanceBar extends StatelessWidget {
  final double closingBalance;
  final String closingBalanceType;
  final double horizontalPadding;

  const _ClosingBalanceBar({
    required this.closingBalance,
    required this.closingBalanceType,
    required this.horizontalPadding,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        width: double.infinity,
        color: AppColors.summaryBackground,
        padding: EdgeInsets.fromLTRB(horizontalPadding, 12, horizontalPadding, 12),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'CLOSING BALANCE',
              style: TextStyle(color: Colors.white.withValues(alpha: 0.6), fontSize: 11, letterSpacing: 0.5),
            ),
            Text(
              '${formatIndianAmount(closingBalance)} $closingBalanceType',
              style: const TextStyle(color: AppColors.balanceOrange, fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }
}
