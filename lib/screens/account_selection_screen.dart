import 'package:flutter/material.dart';
import '../database/app_database.dart';
import '../models/account_summary.dart';
import '../models/financial_year_option.dart';
import '../services/account_repository.dart';
import '../services/cached_account_repository.dart';
import '../services/http_account_repository.dart';
import '../services/recent_accounts_store.dart';
import '../theme/app_colors.dart';
import '../utils/responsive.dart';
import '../widgets/account_list_tile.dart';
import '../widgets/connection_error_dialog.dart';
import '../widgets/recent_account_card.dart';
import '../widgets/sticky_header_delegate.dart';
import 'statement_screen.dart';

const _avatarColors = [
  AppColors.dateBlue,
  AppColors.balanceOrange,
  AppColors.debit,
  AppColors.actionPill,
  AppColors.credit,
  AppColors.brandRed,
];

Color _avatarColorFor(String letter) {
  final index = letter.isEmpty ? 0 : letter.codeUnitAt(0) % _avatarColors.length;
  return _avatarColors[index];
}

/// Account selection screen shown after picking a financial year. Fetches
/// all ledger accounts from AccountMaster (alphabetically), a search bar
/// filters them by name, and the 2 most recently opened accounts show
/// under "Recently Viewed". Tapping any account opens StatementScreen for
/// that real accountId and the selected financial year.
class AccountSelectionScreen extends StatefulWidget {
  final String companyCode;
  final String companyName;
  final String companyPanNo;
  final String companyGstNo;
  final FinancialYearOption financialYear;
  final AccountRepository? repository;

  /// Non-null only for an Agent device (see MainMenuScreen) — this
  /// device's own AccountID in this firm's AccountMaster, resolved from
  /// its registered phone number. Restricts the account list to
  /// AgentID = this value, and is carried into StatementScreen so the
  /// same restriction applies there too.
  final int? agentAccountId;

  /// When set, tapping an account calls this instead of opening
  /// StatementScreen — lets other modules (e.g. Scan Stock) reuse this
  /// exact list and choose their own destination. Such flows don't
  /// record or show Recently Viewed.
  final ValueChanged<AccountSummary>? onAccountSelected;

  const AccountSelectionScreen({
    super.key,
    required this.companyCode,
    required this.companyName,
    required this.companyPanNo,
    required this.companyGstNo,
    required this.financialYear,
    this.repository,
    this.agentAccountId,
    this.onAccountSelected,
  });

  @override
  State<AccountSelectionScreen> createState() => _AccountSelectionScreenState();
}

class _AccountSelectionScreenState extends State<AccountSelectionScreen> {
  // Cached (stale-while-revalidate) over the PHP HTTP API — this is the
  // ~1800-row AccountMaster table, the slow one over mobile networks. To
  // revert to an uncached fetch: pass HttpAccountRepository() directly.
  // To revert the remote side to the direct mssql socket connection: use
  // SqlServerAccountRepository (lib/services/sql_server_account_repository.dart,
  // unchanged) as `remote`.
  //
  // An Agent device (agentAccountId != null) always bypasses the cache —
  // the cached table isn't scoped by AgentID, so caching a filtered
  // subset risks showing stale/wrong accounts if this device's AgentID
  // filter ever changes.
  late final AccountRepository _repository = widget.repository ??
      (widget.agentAccountId != null
          ? HttpAccountRepository()
          : CachedAccountRepository(
              remote: HttpAccountRepository(),
              database: AppDatabase.instance,
            ));

  // Only non-null when _repository is the cached implementation — lets the
  // UI watch the local SQLite cache reactively instead of only ever
  // reflecting what was true at the last fetch call. Fake/test
  // repositories and any plain Http/SqlServer repository fall back to the
  // one-shot future below with no behavior change.
  CachedAccountRepository? get _cachedRepository {
    final repository = _repository;
    return repository is CachedAccountRepository ? repository : null;
  }

  late Future<List<AccountSummary>> _initialLoad;
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void initState() {
    super.initState();
    _initialLoad = _repository.fetchAccounts(widget.companyCode, agentAccountId: widget.agentAccountId);
    // Fire-and-forget side watcher: shows the "No Internet Connection"
    // dialog on a cold-start failure, without disturbing the future that
    // the FutureBuilder below awaits for its own error rendering.
    _initialLoad.then((_) {}, onError: (Object error) {
      if (!mounted) return;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) showConnectionErrorDialog(context, error);
      });
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _onRefresh() async {
    try {
      final cached = _cachedRepository;
      if (cached != null) {
        await cached.refreshNow(widget.companyCode);
      } else {
        final next = _repository.fetchAccounts(widget.companyCode, agentAccountId: widget.agentAccountId);
        setState(() => _initialLoad = next);
        await next;
      }
    } catch (error) {
      if (mounted) await showConnectionErrorDialog(context, error);
    }
  }

  Future<void> _onAccountTapped(AccountSummary account) async {
    final onAccountSelected = widget.onAccountSelected;
    if (onAccountSelected != null) {
      onAccountSelected(account);
      return;
    }
    RecentAccountsStore.instance.markViewed(account);
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => StatementScreen(
          companyCode: widget.companyCode,
          companyName: widget.companyName,
          companyPanNo: widget.companyPanNo,
          companyGstNo: widget.companyGstNo,
          accountId: account.id,
          financialYear: widget.financialYear,
          agentAccountId: widget.agentAccountId,
        ),
      ),
    );
    if (mounted) setState(() {});
  }

  List<AccountSummary> _filtered(List<AccountSummary> accounts) {
    if (_query.isEmpty) return accounts;
    final q = _query.toLowerCase();
    return accounts.where((a) => a.name.toLowerCase().contains(q) || a.id.toString().contains(q)).toList();
  }

  Widget _buildAccountsSliver(double hPad, List<AccountSummary> accounts) {
    final filtered = _filtered(accounts);

    if (filtered.isEmpty) {
      return SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Center(
            child: Text(
              'No matching accounts',
              style: TextStyle(color: Colors.grey.shade600),
            ),
          ),
        ),
      );
    }

    return SliverPadding(
      padding: EdgeInsets.fromLTRB(hPad, 0, hPad, 16),
      sliver: SliverList.separated(
        itemCount: filtered.length,
        separatorBuilder: (context, index) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          final account = filtered[index];
          return AccountListTile(
            letter: account.letter,
            avatarColor: _avatarColorFor(account.letter),
            name: account.name,
            idLabel: account.idLabel,
            gst: (account.gstNo != null && account.gstNo!.isNotEmpty) ? account.gstNo : null,
            onTap: () => _onAccountTapped(account),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final sectionLabelStyle = TextStyle(
      fontSize: 11,
      fontWeight: FontWeight.w700,
      letterSpacing: 0.6,
      color: Colors.grey.shade500,
    );
    // Recently Viewed belongs to Account Statement only — a custom
    // onAccountSelected flow (Scan Stock) neither records nor shows it.
    final recent = widget.onAccountSelected != null ? const <AccountSummary>[] : RecentAccountsStore.instance.recent;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black87),
      ),
      body: SafeArea(
        top: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final hPad = responsiveHorizontalPadding(constraints.maxWidth);
            return RefreshIndicator(
              onRefresh: _onRefresh,
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(hPad, 0, hPad, 0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.calendar_today, size: 13, color: AppColors.dateBlue),
                              const SizedBox(width: 6),
                              Text(
                                'FINANCIAL YEAR: ${widget.financialYear.label}',
                                style: const TextStyle(
                                  color: AppColors.dateBlue,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.4,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 18),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Select Account',
                                      style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: Colors.black87),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      widget.onAccountSelected != null
                                          ? 'Select party to scan stock'
                                          : 'Choose a ledger to view detailed statements',
                                      style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
                                    ),
                                  ],
                                ),
                              ),
                              Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  color: AppColors.actionPill.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                alignment: Alignment.center,
                                child: const Icon(Icons.account_balance, color: AppColors.actionPill),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                        ],
                      ),
                    ),
                  ),
                  SliverPersistentHeader(
                    pinned: true,
                    delegate: StickyHeaderDelegate(
                      height: 72,
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(hPad, 12, hPad, 12),
                        child: TextField(
                          controller: _searchController,
                          onChanged: (value) => setState(() => _query = value),
                          decoration: InputDecoration(
                            hintText: 'Search account name or ID...',
                            hintStyle: TextStyle(color: Colors.grey.shade500, fontSize: 14),
                            prefixIcon: Icon(Icons.search, color: Colors.grey.shade500),
                            filled: true,
                            fillColor: Colors.grey.shade100,
                            contentPadding: const EdgeInsets.symmetric(vertical: 14),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide.none,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(hPad, 0, hPad, 0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (recent.isNotEmpty) ...[
                            const SizedBox(height: 10),
                            Text('RECENTLY VIEWED', style: sectionLabelStyle),
                            const SizedBox(height: 10),
                            IntrinsicHeight(
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  for (var i = 0; i < recent.length; i++) ...[
                                    if (i > 0) const SizedBox(width: 12),
                                    Expanded(
                                      child: RecentAccountCard(
                                        icon: Icons.history,
                                        name: recent[i].name,
                                        idLabel: recent[i].idLabel,
                                        onTap: () => _onAccountTapped(recent[i]),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                          const SizedBox(height: 24),
                          Text('ALL ACCOUNTS', style: sectionLabelStyle),
                          const SizedBox(height: 10),
                        ],
                      ),
                    ),
                  ),
                  FutureBuilder<List<AccountSummary>>(
                    future: _initialLoad,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const SliverToBoxAdapter(
                          child: Padding(
                            padding: EdgeInsets.all(24),
                            child: Center(child: CircularProgressIndicator()),
                          ),
                        );
                      }
                      if (snapshot.hasError) {
                        return SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Center(
                              child: Text(
                                'Could not load accounts.\n${snapshot.error}',
                                textAlign: TextAlign.center,
                                style: const TextStyle(color: Colors.black54),
                              ),
                            ),
                          ),
                        );
                      }

                      final cached = _cachedRepository;
                      if (cached == null) {
                        return _buildAccountsSliver(hPad, snapshot.data ?? const []);
                      }

                      return StreamBuilder<List<AccountSummary>>(
                        stream: cached.watchAccounts(widget.companyCode),
                        initialData: snapshot.data,
                        builder: (context, streamSnapshot) {
                          return _buildAccountsSliver(hPad, streamSnapshot.data ?? const []);
                        },
                      );
                    },
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
