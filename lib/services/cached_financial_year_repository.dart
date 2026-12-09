import 'dart:async';
import '../database/app_database.dart';
import '../models/financial_year_option.dart';
import 'financial_year_repository.dart';

/// Stale-while-revalidate cache over another FinancialYearRepository
/// (the "remote" source — HTTP API or direct SQL Server): if a cached
/// copy exists, it's returned immediately for a fast startup, while a
/// full refresh runs in the background and overwrites the cache for next
/// time. If the cache is empty (first run), it waits on the remote fetch
/// directly and seeds the cache from it.
///
/// Scoped per [databaseName] (the selected firm's CompCode) — see
/// AppDatabase's doc comment for why just these tables are cached.
class CachedFinancialYearRepository implements FinancialYearRepository {
  final FinancialYearRepository _remote;
  final AppDatabase _db;

  CachedFinancialYearRepository({
    required FinancialYearRepository remote,
    required AppDatabase database,
  })  : _remote = remote,
        _db = database;

  @override
  Future<List<FinancialYearOption>> fetchFinancialYears(String databaseName) async {
    final cached = await _readCache(databaseName);

    if (cached.isNotEmpty) {
      // Fire-and-forget: keep the cache correct for the next launch
      // without making this call wait on the network.
      unawaited(_refresh(databaseName));
      return cached;
    }

    final fresh = await _remote.fetchFinancialYears(databaseName);
    await _writeCache(databaseName, fresh);
    return fresh;
  }

  Future<void> _refresh(String databaseName) async {
    try {
      final fresh = await _remote.fetchFinancialYears(databaseName);
      await _writeCache(databaseName, fresh);
    } catch (_) {
      // Best-effort: the cached data already shown stays valid until the
      // next successful refresh.
    }
  }

  /// Explicit, user-triggered refresh (e.g. pull-to-refresh). Unlike
  /// [_refresh], errors are NOT swallowed — they propagate so the caller
  /// can show feedback (a "No Internet Connection" dialog).
  Future<void> refreshNow(String databaseName) async {
    final fresh = await _remote.fetchFinancialYears(databaseName);
    await _writeCache(databaseName, fresh);
  }

  /// Reactive read of the cache for [databaseName]: emits a new list
  /// automatically whenever anything writes to cached_financial_years
  /// (the background refresh above, or [refreshNow]), so the UI updates
  /// itself mid-session without polling or a manual re-fetch.
  Stream<List<FinancialYearOption>> watchFinancialYears(String databaseName) {
    final query = _db.select(_db.cachedFinancialYears)..where((t) => t.companyCode.equals(databaseName));
    return query.watch().map(
          (rows) => [
            for (final row in rows)
              FinancialYearOption(
                id: row.id,
                label: row.label,
                dtFrom: row.dtFrom,
                dtTo: row.dtTo,
                isDefault: row.isDefaultYear,
              ),
          ],
        );
  }

  Future<List<FinancialYearOption>> _readCache(String databaseName) async {
    final query = _db.select(_db.cachedFinancialYears)..where((t) => t.companyCode.equals(databaseName));
    final rows = await query.get();
    return [
      for (final row in rows)
        FinancialYearOption(
          id: row.id,
          label: row.label,
          dtFrom: row.dtFrom,
          dtTo: row.dtTo,
          isDefault: row.isDefaultYear,
        ),
    ];
  }

  Future<void> _writeCache(String databaseName, List<FinancialYearOption> years) {
    return _db.replaceFinancialYears(databaseName, [
      for (final year in years)
        CachedFinancialYearsCompanion.insert(
          companyCode: databaseName,
          id: year.id,
          label: year.label,
          dtFrom: year.dtFrom,
          dtTo: year.dtTo,
          isDefaultYear: year.isDefault,
        ),
    ]);
  }
}
