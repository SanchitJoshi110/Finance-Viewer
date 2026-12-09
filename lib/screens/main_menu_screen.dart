import 'dart:async';

import 'package:flutter/material.dart';
import '../models/account_summary.dart';
import '../models/dashboard_summary.dart';
import '../models/financial_year_option.dart';
import '../models/invoice.dart';
import '../services/agent_account_repository.dart';
import '../services/dashboard_cache.dart';
import '../services/dashboard_summary_repository.dart';
import '../services/device_activation_store.dart';
import '../services/http_agent_account_repository.dart';
import '../services/http_dashboard_summary_repository.dart';
import '../services/http_invoice_repository.dart';
import '../services/invoice_repository.dart';
import '../theme/app_colors.dart';
import '../utils/indian_number_format.dart';
import 'account_screen.dart';
import 'account_selection_screen.dart';
import 'agent_not_linked_screen.dart';
import 'cart_screen.dart';
import 'firm_selection_screen.dart';
import 'invoices_screen.dart';
import 'stock_menu_screen.dart';
import 'trial_balance_screen.dart';

/// Everything the Home dashboard's two stat rows need, fetched together
/// so the whole dashboard settles in one loading state. Small and flat by
/// design (counts/totals, not raw bill rows) so the whole thing can be
/// cached as one JSON blob — see DashboardCache/toJson/fromJson.
class _HomeDashboardData {
  final DashboardSummary summary;
  final int todaysBillCount;
  final double todaysBillTotal;

  /// True only for data that just came straight off a live fetch in this
  /// app session — false for anything read back from DashboardCache,
  /// regardless of how recently it was written. Drives the "Synced" /
  /// "Syncing…" indicator on the Net Balance card, not persisted itself
  /// (a cache entry is by definition not "fresh" the moment it's read
  /// back — see fromJson).
  final bool isFresh;

  const _HomeDashboardData({
    required this.summary,
    required this.todaysBillCount,
    required this.todaysBillTotal,
    required this.isFresh,
  });

  Map<String, dynamic> toJson() => {
        'netReceivableBalance': summary.netReceivableBalance,
        'netReceivableBalanceType': summary.netReceivableBalanceType,
        'itemsUnderReorderCount': summary.itemsUnderReorderCount,
        'todaysBillCount': todaysBillCount,
        'todaysBillTotal': todaysBillTotal,
      };

  static _HomeDashboardData? fromJson(Map<String, dynamic> json) {
    try {
      return _HomeDashboardData(
        summary: DashboardSummary(
          netReceivableBalance: (json['netReceivableBalance'] as num).toDouble(),
          netReceivableBalanceType: json['netReceivableBalanceType'] as String,
          itemsUnderReorderCount: json['itemsUnderReorderCount'] as int,
        ),
        todaysBillCount: json['todaysBillCount'] as int,
        todaysBillTotal: (json['todaysBillTotal'] as num).toDouble(),
        isFresh: false,
      );
    } catch (_) {
      return null; // Corrupt/old-shape cache entry — treat as a miss.
    }
  }
}

/// The app's Home tab — shown right after picking a financial year (see
/// LandingScreen). A dashboard for the selected firm/year (Net Receivable
/// Balance, today's billing, low-stock alert — see DashboardSummary/
/// dashboard_summary.php for exactly how each figure is computed) plus
/// the Core Modules that used to be this screen's whole content.
///
/// For an Agent device (DeviceActivationStore.isAgent — see api_mysql's
/// Agent field / admin_tool's "Agent Wise" toggle), this is also where
/// this device's own AccountID gets resolved for the *selected* firm
/// (AccountMaster is per-company, so this can't happen any earlier —
/// see AgentAccountRepository), before the dashboard is even shown. That
/// AccountID is then threaded into every AccountMaster-backed screen
/// below as an AgentID filter. A non-agent device skips all of this
/// entirely and behaves exactly as before.
class MainMenuScreen extends StatefulWidget {
  final String companyCode;
  final String companyName;
  final String companyPanNo;
  final String companyGstNo;
  final String companyStation;
  final FinancialYearOption financialYear;
  final AgentAccountRepository? agentAccountRepository;
  final DashboardSummaryRepository? dashboardSummaryRepository;
  final InvoiceRepository? invoiceRepository;

  const MainMenuScreen({
    super.key,
    required this.companyCode,
    required this.companyName,
    required this.companyPanNo,
    required this.companyGstNo,
    required this.financialYear,
    this.companyStation = '',
    this.agentAccountRepository,
    this.dashboardSummaryRepository,
    this.invoiceRepository,
  });

  @override
  State<MainMenuScreen> createState() => _MainMenuScreenState();
}

class _MainMenuScreenState extends State<MainMenuScreen> {
  late final AgentAccountRepository _agentAccountRepository =
      widget.agentAccountRepository ?? HttpAgentAccountRepository();
  late final DashboardSummaryRepository _dashboardSummaryRepository =
      widget.dashboardSummaryRepository ?? HttpDashboardSummaryRepository();
  late final InvoiceRepository _invoiceRepository = widget.invoiceRepository ?? HttpInvoiceRepository();

  late final Future<int?> _agentAccountIdLoad = _resolveAgentAccountId();

  // Memoized on first access (via _dashboardFutureFor) rather than in
  // initState, since the non-agent path knows agentAccountId (null)
  // immediately but the agent path only learns it after
  // _agentAccountIdLoad resolves.
  Future<_HomeDashboardData>? _dashboardFuture;

  Future<int?> _resolveAgentAccountId() async {
    final phone = DeviceActivationStore.instance.phone;
    if (phone == null || phone.isEmpty) {
      // No phone number persisted on this device at all — distinct from
      // "phone number not found in AccountMaster" (see AgentNotLinkedScreen).
      throw StateError('No phone number is saved on this device.');
    }
    return _agentAccountRepository.resolveAccountId(
      databaseName: widget.companyCode,
      phone: phone,
    );
  }

  // Stale-while-revalidate, same idea as CachedCompanyRepository: a cache
  // hit renders instantly (no spinner) while a live refresh runs behind
  // it and silently swaps in once ready — see DashboardCache. Without
  // this, every cold start showed a blank stats section for as long as
  // both SQL Server round trips took, which read as janky/disjointed
  // against the rest of the dashboard rendering instantly.
  Future<_HomeDashboardData> _dashboardFutureFor(int? agentAccountId) {
    return _dashboardFuture ??= _loadDashboardDataWithCache(agentAccountId);
  }

  Future<_HomeDashboardData> _loadDashboardDataWithCache(int? agentAccountId) async {
    final cachedJson = await DashboardCache.instance.read(widget.companyCode, widget.financialYear.tableSuffix);
    final cached = cachedJson == null ? null : _HomeDashboardData.fromJson(cachedJson);

    if (cached != null) {
      unawaited(_refreshInBackground(agentAccountId));
      return cached;
    }

    final fresh = await _loadDashboardData(agentAccountId);
    await DashboardCache.instance.write(widget.companyCode, widget.financialYear.tableSuffix, fresh.toJson());
    return fresh;
  }

  Future<void> _refreshInBackground(int? agentAccountId) async {
    try {
      final fresh = await _loadDashboardData(agentAccountId);
      await DashboardCache.instance.write(widget.companyCode, widget.financialYear.tableSuffix, fresh.toJson());
      if (mounted) {
        setState(() {
          _dashboardFuture = Future.value(fresh);
        });
      }
    } catch (_) {
      // Best-effort: the cached figures already shown stay valid until
      // the next successful refresh (next visit, or the periodic
      // connectivity-driven retries elsewhere already cover true outages).
    }
  }

  Future<_HomeDashboardData> _loadDashboardData(int? agentAccountId) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    // The FY's own end date if it's already fully in the past (a
    // historical year picked from LandingScreen), otherwise today — a
    // "Net Receivable Balance" for a future date makes no sense.
    final asOf = today.isBefore(widget.financialYear.dtTo) ? today : widget.financialYear.dtTo;

    final results = await Future.wait([
      _dashboardSummaryRepository.fetchDashboardSummary(
        financialYearSuffix: widget.financialYear.tableSuffix,
        databaseName: widget.companyCode,
        financialYearStart: widget.financialYear.dtFrom,
        asOf: asOf,
        agentAccountId: agentAccountId,
      ),
      _invoiceRepository.fetchInvoices(
        financialYearSuffix: widget.financialYear.tableSuffix,
        databaseName: widget.companyCode,
        from: today,
        to: today,
        agentAccountId: agentAccountId,
      ),
    ]);

    final todaysBills = results[1] as List<Invoice>;
    return _HomeDashboardData(
      summary: results[0] as DashboardSummary,
      todaysBillCount: todaysBills.length,
      todaysBillTotal: todaysBills.fold<double>(0, (sum, i) => sum + i.amount),
      isFresh: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!DeviceActivationStore.instance.isAgent) {
      return _buildMenu(context, agentAccountId: null);
    }

    return FutureBuilder<int?>(
      future: _agentAccountIdLoad,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        if (snapshot.hasError) {
          return AgentNotLinkedScreen(debugReason: snapshot.error.toString());
        }
        if (snapshot.data == null) {
          return AgentNotLinkedScreen(
            debugReason: 'No account found in ${widget.companyCode} for phone '
                '${DeviceActivationStore.instance.phone}.',
          );
        }
        return _buildMenu(context, agentAccountId: snapshot.data);
      },
    );
  }

  void _switchCompany(BuildContext context) {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (context) => const FirmSelectionScreen()),
      (route) => false,
    );
  }

  Widget _buildMenu(BuildContext context, {required int? agentAccountId}) {
    return Scaffold(
      backgroundColor: AppColors.rowStripe,
      body: SafeArea(
        child: FutureBuilder<_HomeDashboardData>(
          future: _dashboardFutureFor(agentAccountId),
          builder: (context, snapshot) {
            return ListView(
              padding: const EdgeInsets.only(bottom: 16),
              children: [
                _HomeHeader(contactName: DeviceActivationStore.instance.contactName),
                _CompanyBar(
                  companyName: widget.companyName,
                  financialYearLabel: widget.financialYear.label,
                  onSwitch: () => _switchCompany(context),
                ),
                if (snapshot.connectionState == ConnectionState.waiting)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 40),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (snapshot.hasError)
                  Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      'Could not load the dashboard.\n${snapshot.error}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.black54),
                    ),
                  )
                else ...[
                  _NetBalanceCard(summary: snapshot.data!.summary, isFresh: snapshot.data!.isFresh),
                  _StatsRow(
                    todaysBillCount: snapshot.data!.todaysBillCount,
                    todaysBillTotal: snapshot.data!.todaysBillTotal,
                    itemsUnderReorderCount: snapshot.data!.summary.itemsUnderReorderCount,
                  ),
                ],
                _CoreModulesSection(
                  companyCode: widget.companyCode,
                  companyName: widget.companyName,
                  companyPanNo: widget.companyPanNo,
                  companyGstNo: widget.companyGstNo,
                  financialYear: widget.financialYear,
                  agentAccountId: agentAccountId,
                ),
              ],
            );
          },
        ),
      ),
      bottomNavigationBar: _HomeBottomNav(
        onStatementsTap: () => Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) => AccountSelectionScreen(
              companyCode: widget.companyCode,
              companyName: widget.companyName,
              companyPanNo: widget.companyPanNo,
              companyGstNo: widget.companyGstNo,
              financialYear: widget.financialYear,
              agentAccountId: agentAccountId,
            ),
          ),
        ),
        onAccountTap: () => Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) => AccountScreen(
              companyName: widget.companyName,
              companyGstNo: widget.companyGstNo,
              companyStation: widget.companyStation,
              financialYear: widget.financialYear,
            ),
          ),
        ),
      ),
    );
  }
}

/// "MultiProViewer" branding + this device's own contact-name initial —
/// no notification bell (nothing in this app produces notifications).
class _HomeHeader extends StatelessWidget {
  final String? contactName;

  const _HomeHeader({required this.contactName});

  @override
  Widget build(BuildContext context) {
    final initial = (contactName != null && contactName!.trim().isNotEmpty)
        ? contactName!.trim()[0].toUpperCase()
        : '?';

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.asset('multipro-logo.png', width: 32, height: 32),
          ),
          const SizedBox(width: 10),
          const Text(
            'MultiProViewer',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: Colors.black87),
          ),
          const Spacer(),
          Container(
            width: 36,
            height: 36,
            decoration: const BoxDecoration(color: AppColors.brandRed, shape: BoxShape.circle),
            alignment: Alignment.center,
            child: Text(
              initial,
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
            ),
          ),
        ],
      ),
    );
  }
}

/// Selected firm + financial year, with a "Switch" action back to
/// FirmSelectionScreen — the fixed briefcase icon (not the app's own
/// logo) marks this row as "the company you're currently working in",
/// distinct from the app-branding logo above.
class _CompanyBar extends StatelessWidget {
  final String companyName;
  final String financialYearLabel;
  final VoidCallback onSwitch;

  const _CompanyBar({
    required this.companyName,
    required this.financialYearLabel,
    required this.onSwitch,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(color: AppColors.headerBackground, borderRadius: BorderRadius.circular(10)),
              alignment: Alignment.center,
              child: const Icon(Icons.business_outlined, color: Colors.white, size: 19),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    companyName,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.bold, color: Colors.black87),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'FY $financialYearLabel',
                    style: TextStyle(fontSize: 11.5, color: Colors.grey.shade600, fontWeight: FontWeight.w500),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            OutlinedButton(
              onPressed: onSwitch,
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.dateBlue,
                side: BorderSide(color: AppColors.dateBlue.withValues(alpha: 0.4)),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              child: const Text('Switch', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
            ),
          ],
        ),
      ),
    );
  }
}

/// Net Receivable Balance across every "PARTY ACCOUNT" (AccountMaster.
/// GroupID = 1 — real trading parties, not cash/bank/expense/capital
/// accounts), as of today — see DashboardSummary/dashboard_summary.php.
class _NetBalanceCard extends StatelessWidget {
  final DashboardSummary summary;

  /// True once this figure came straight off a live fetch this session —
  /// false while a cached (possibly from an earlier visit) figure is
  /// showing and a background refresh hasn't completed yet. Drives the
  /// "Synced"/"Syncing…" indicator below the amount, so the user always
  /// knows whether what they're looking at is confirmed current or not.
  final bool isFresh;

  const _NetBalanceCard({required this.summary, required this.isFresh});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
        decoration: BoxDecoration(
          color: AppColors.headerBackground,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  'NET RECEIVABLE BALANCE',
                  style: TextStyle(color: Colors.white.withValues(alpha: 0.6), fontSize: 11, letterSpacing: 0.5),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(
                    color: (summary.netReceivableBalanceType == 'DR' ? AppColors.credit : AppColors.debit)
                        .withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(5),
                  ),
                  child: Text(
                    summary.netReceivableBalanceType,
                    style: TextStyle(
                      color: summary.netReceivableBalanceType == 'DR' ? AppColors.credit : AppColors.debit,
                      fontSize: 9.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      '₹${formatIndianAmount(summary.netReceivableBalance)}',
                      style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Row(
                    children: [
                      Icon(
                        summary.netReceivableBalanceType == 'DR' ? Icons.trending_up : Icons.trending_down,
                        size: 14,
                        color: summary.netReceivableBalanceType == 'DR' ? AppColors.credit : AppColors.debit,
                      ),
                      const SizedBox(width: 3),
                      Text(
                        summary.netReceivableBalanceType == 'DR' ? 'Receivable' : 'Payable',
                        style: TextStyle(
                          color: summary.netReceivableBalanceType == 'DR' ? AppColors.credit : AppColors.debit,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: isFresh ? AppColors.debit : Colors.white.withValues(alpha: 0.4),
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  isFresh ? 'Synced' : 'Syncing…',
                  style: TextStyle(
                    color: isFresh ? AppColors.debit : Colors.white.withValues(alpha: 0.6),
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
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

/// Today's billing + the low-stock alert — see MainMenuScreen's own doc
/// comment for exactly how each is fetched.
class _StatsRow extends StatelessWidget {
  final int todaysBillCount;
  final double todaysBillTotal;
  final int itemsUnderReorderCount;

  const _StatsRow({
    required this.todaysBillCount,
    required this.todaysBillTotal,
    required this.itemsUnderReorderCount,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      child: Row(
        children: [
          Expanded(
            child: _StatCard(
              icon: Icons.receipt_long_outlined,
              iconColor: AppColors.dateBlue,
              tag: 'TODAY',
              title: '$todaysBillCount Bills',
              subtitle: '₹${formatIndianAmount(todaysBillTotal)}',
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _StatCard(
              icon: Icons.inventory_2_outlined,
              iconColor: AppColors.balanceOrange,
              tag: itemsUnderReorderCount > 0 ? 'ATTENTION' : null,
              title: '$itemsUnderReorderCount Items',
              subtitle: 'Under reorder level',
            ),
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String? tag;
  final String title;
  final String subtitle;

  const _StatCard({
    required this.icon,
    required this.iconColor,
    required this.tag,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: iconColor, size: 18),
              const Spacer(),
              if (tag != null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppColors.balanceOrange.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(5),
                  ),
                  child: Text(
                    tag!,
                    style: const TextStyle(color: AppColors.balanceOrange, fontSize: 8.5, fontWeight: FontWeight.w700),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black87)),
          const SizedBox(height: 2),
          Text(subtitle, style: TextStyle(fontSize: 11.5, color: Colors.grey.shade600)),
        ],
      ),
    );
  }
}

class _CoreModulesSection extends StatelessWidget {
  final String companyCode;
  final String companyName;
  final String companyPanNo;
  final String companyGstNo;
  final FinancialYearOption financialYear;
  final int? agentAccountId;

  const _CoreModulesSection({
    required this.companyCode,
    required this.companyName,
    required this.companyPanNo,
    required this.companyGstNo,
    required this.financialYear,
    required this.agentAccountId,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Core Modules',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black87),
          ),
          const SizedBox(height: 12),
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1.5,
            children: [
              _ModuleTile(
                icon: Icons.receipt_long_outlined,
                iconBackground: AppColors.headerBackground,
                title: 'Statement',
                onTap: () => _openStatement(context),
              ),
              _ModuleTile(
                icon: Icons.request_quote_outlined,
                iconBackground: AppColors.debit,
                title: 'Invoices',
                onTap: () => _openInvoices(context, isCreditNote: false),
              ),
              _ModuleTile(
                icon: Icons.receipt_outlined,
                iconBackground: AppColors.credit,
                title: 'Credit Note',
                onTap: () => _openInvoices(context, isCreditNote: true),
              ),
              _ModuleTile(
                icon: Icons.inventory_2_outlined,
                iconBackground: AppColors.balanceOrange,
                title: 'Stock Ledger',
                onTap: () => _openStock(context),
              ),
              _ModuleTile(
                icon: Icons.balance_outlined,
                iconBackground: AppColors.actionPill,
                title: 'Trial Balance',
                onTap: () => _openTrialBalance(context),
              ),
              _ModuleTile(
                icon: Icons.qr_code_scanner,
                iconBackground: AppColors.dateBlue,
                title: 'Scan Stock',
                onTap: () => _openScanStock(context),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _openStatement(BuildContext context) {
    // Handled from the bottom nav's "Statements" tab today — Core
    // Modules' own tile just reuses the exact same destination so both
    // entry points behave identically.
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => AccountSelectionScreen(
          companyCode: companyCode,
          companyName: companyName,
          companyPanNo: companyPanNo,
          companyGstNo: companyGstNo,
          financialYear: financialYear,
          agentAccountId: agentAccountId,
        ),
      ),
    );
  }

  void _openScanStock(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => AccountSelectionScreen(
          companyCode: companyCode,
          companyName: companyName,
          companyPanNo: companyPanNo,
          companyGstNo: companyGstNo,
          financialYear: financialYear,
          agentAccountId: agentAccountId,
          onAccountSelected: (account) => _openCart(context, account),
        ),
      ),
    );
  }

  void _openCart(BuildContext context, AccountSummary account) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => CartScreen(
          account: account,
          financialYear: financialYear,
          databaseName: companyCode,
        ),
      ),
    );
  }

  void _openInvoices(BuildContext context, {required bool isCreditNote}) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => InvoicesScreen(
          companyCode: companyCode,
          companyName: companyName,
          financialYear: financialYear,
          agentAccountId: agentAccountId,
          isCreditNote: isCreditNote,
        ),
      ),
    );
  }

  void _openStock(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => StockMenuScreen(
          companyCode: companyCode,
          companyName: companyName,
          financialYear: financialYear,
        ),
      ),
    );
  }

  void _openTrialBalance(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => TrialBalanceScreen(
          companyCode: companyCode,
          companyName: companyName,
          financialYear: financialYear,
          agentAccountId: agentAccountId,
        ),
      ),
    );
  }
}

class _ModuleTile extends StatelessWidget {
  final IconData icon;
  final Color iconBackground;
  final String title;
  final VoidCallback onTap;

  const _ModuleTile({
    required this.icon,
    required this.iconBackground,
    required this.title,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(color: iconBackground, borderRadius: BorderRadius.circular(10)),
                alignment: Alignment.center,
                child: Icon(icon, color: Colors.white, size: 19),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.bold, color: Colors.black87),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Home / Statements / Account — Home is this screen itself (always the
/// selected tab here, since Statements/Account are pushed as separate
/// screens rather than kept alive in an IndexedStack).
class _HomeBottomNav extends StatelessWidget {
  final VoidCallback onStatementsTap;
  final VoidCallback onAccountTap;

  const _HomeBottomNav({required this.onStatementsTap, required this.onAccountTap});

  @override
  Widget build(BuildContext context) {
    return NavigationBar(
      selectedIndex: 0,
      onDestinationSelected: (index) {
        if (index == 1) onStatementsTap();
        if (index == 2) onAccountTap();
      },
      destinations: const [
        NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Home'),
        NavigationDestination(icon: Icon(Icons.receipt_long_outlined), label: 'Statements'),
        NavigationDestination(icon: Icon(Icons.account_circle_outlined), label: 'Account'),
      ],
    );
  }
}
