import 'package:flutter/material.dart';
import '../database/app_database.dart';
import '../models/financial_year_option.dart';
import '../services/cached_financial_year_repository.dart';
import '../services/financial_year_repository.dart';
import '../services/http_financial_year_repository.dart';
import '../theme/app_colors.dart';
import '../widgets/connection_error_dialog.dart';
import '../widgets/financial_year_card.dart';
import 'main_menu_screen.dart';

class LandingScreen extends StatefulWidget {
  final String companyCode;
  final String companyName;
  final String companyPanNo;
  final String companyGstNo;
  final String companyStation;
  final FinancialYearRepository? repository;

  const LandingScreen({
    super.key,
    required this.companyCode,
    required this.companyName,
    required this.companyPanNo,
    required this.companyGstNo,
    this.companyStation = '',
    this.repository,
  });

  @override
  State<LandingScreen> createState() => _LandingScreenState();
}

class _LandingScreenState extends State<LandingScreen> {
  // Cached (stale-while-revalidate) over the PHP HTTP API. To revert to
  // an uncached fetch: pass HttpFinancialYearRepository() directly. To
  // revert the remote side to the direct mssql socket connection: use
  // SqlServerFinancialYearRepository (lib/services/
  // sql_server_financial_year_repository.dart, unchanged) as `remote`.
  late final FinancialYearRepository _repository = widget.repository ??
      CachedFinancialYearRepository(
        remote: HttpFinancialYearRepository(),
        database: AppDatabase.instance,
      );

  // Only non-null when _repository is the cached implementation — lets the
  // UI watch the local SQLite cache reactively (auto-updates the instant a
  // background or manual refresh writes new data) instead of only ever
  // reflecting what was true at the last fetch call. Fake/test repositories
  // and any plain Http/SqlServer repository fall back to the one-shot
  // future below with no behavior change.
  CachedFinancialYearRepository? get _cachedRepository {
    final repository = _repository;
    return repository is CachedFinancialYearRepository ? repository : null;
  }

  late Future<List<FinancialYearOption>> _initialLoad;
  FinancialYearOption? _selected;

  @override
  void initState() {
    super.initState();
    _initialLoad = _repository.fetchFinancialYears(widget.companyCode);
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

  Future<void> _onRefresh() async {
    try {
      final cached = _cachedRepository;
      if (cached != null) {
        await cached.refreshNow(widget.companyCode);
      } else {
        final next = _repository.fetchFinancialYears(widget.companyCode);
        setState(() => _initialLoad = next);
        await next;
      }
    } catch (error) {
      if (mounted) await showConnectionErrorDialog(context, error);
    }
  }

  /// Current period first, then the rest newest-to-oldest.
  List<FinancialYearOption> _sortedForDisplay(List<FinancialYearOption> years) {
    final sorted = [...years]..sort((a, b) => b.dtFrom.compareTo(a.dtFrom));
    final defaultIndex = sorted.indexWhere((y) => y.isDefault);
    if (defaultIndex > 0) {
      sorted.insert(0, sorted.removeAt(defaultIndex));
    }
    return sorted;
  }

  /// The current year is "CURRENT PERIOD", the one right after it (most
  /// recent past year) is "PREVIOUS PERIOD", and anything older than that
  /// is "AUDITED PERIOD" — a closed, already-audited past year.
  String _labelFor(int indexInSortedList) {
    switch (indexInSortedList) {
      case 0:
        return 'CURRENT PERIOD';
      case 1:
        return 'PREVIOUS PERIOD';
      default:
        return 'AUDITED PERIOD';
    }
  }

  void _continue(FinancialYearOption selected) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => MainMenuScreen(
          companyCode: widget.companyCode,
          companyName: widget.companyName,
          companyPanNo: widget.companyPanNo,
          companyGstNo: widget.companyGstNo,
          companyStation: widget.companyStation,
          financialYear: selected,
        ),
      ),
    );
  }

  Widget _buildYearsList(List<FinancialYearOption> rawYears) {
    if (rawYears.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 24),
        child: Text(
          'No financial years found.',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.black54),
        ),
      );
    }

    final years = _sortedForDisplay(rawYears);
    // Re-sync to the current list by id (not object identity) — a fresh
    // watch()/refresh emission rebuilds every FinancialYearOption instance,
    // so holding on to the old object would silently stop matching it.
    final previousSelection = _selected;
    _selected = previousSelection == null
        ? years.firstWhere((y) => y.isDefault, orElse: () => years.first)
        : years.firstWhere((y) => y == previousSelection, orElse: () => previousSelection);

    return Column(
      children: [
        for (var i = 0; i < years.length; i++) ...[
          FinancialYearCard(
            periodLabel: _labelFor(i),
            yearRange: 'FY ${years[i].label}',
            selected: _selected == years[i],
            onTap: () => _continue(years[i]),
          ),
          const SizedBox(height: 12),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(gradient: AppColors.backgroundGradient),
        child: SafeArea(
          child: RefreshIndicator(
            onRefresh: _onRefresh,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Select Financial Year',
                              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.black87),
                            ),
                            const SizedBox(height: 6),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Padding(
                                  padding: const EdgeInsets.only(top: 6),
                                  child: Container(
                                    width: 6,
                                    height: 6,
                                    decoration: const BoxDecoration(color: AppColors.debit, shape: BoxShape.circle),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    widget.companyName,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: const BoxDecoration(
                              color: AppColors.brandRed,
                              shape: BoxShape.circle,
                            ),
                            alignment: Alignment.center,
                            child: const Text(
                              'M',
                              style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'MultiPro Software',
                            style: TextStyle(fontSize: 9, color: Colors.grey.shade600),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 28),
                  Text(
                    'AVAILABLE PERIODS',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.6,
                      color: Colors.grey.shade500,
                    ),
                  ),
                  const SizedBox(height: 12),
                  FutureBuilder<List<FinancialYearOption>>(
                    future: _initialLoad,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Padding(
                          padding: EdgeInsets.symmetric(vertical: 24),
                          child: Center(child: CircularProgressIndicator()),
                        );
                      }
                      if (snapshot.hasError) {
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 24),
                          child: Text(
                            'Could not load financial years.\n${snapshot.error}',
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: Colors.black54),
                          ),
                        );
                      }

                      final cached = _cachedRepository;
                      if (cached == null) {
                        return _buildYearsList(snapshot.data ?? const []);
                      }

                      return StreamBuilder<List<FinancialYearOption>>(
                        stream: cached.watchFinancialYears(widget.companyCode),
                        initialData: snapshot.data,
                        builder: (context, streamSnapshot) {
                          return _buildYearsList(streamSnapshot.data ?? const []);
                        },
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
