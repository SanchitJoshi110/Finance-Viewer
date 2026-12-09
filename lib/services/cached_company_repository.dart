import 'dart:async';
import 'package:drift/drift.dart';
import '../database/app_database.dart';
import '../models/company_summary.dart';
import 'company_repository.dart';

/// Stale-while-revalidate cache over another CompanyRepository (the
/// "remote" source — HTTP API or direct SQL Server): if a cached copy
/// exists, it's returned immediately for a fast startup, while a full
/// refresh runs in the background and overwrites the cache for next time.
/// If the cache is empty (first run), it waits on the remote fetch
/// directly and seeds the cache from it. Not company-scoped — this is the
/// top-level firm list itself.
class CachedCompanyRepository implements CompanyRepository {
  final CompanyRepository _remote;
  final AppDatabase _db;

  CachedCompanyRepository({
    required CompanyRepository remote,
    required AppDatabase database,
  })  : _remote = remote,
        _db = database;

  @override
  Future<List<CompanySummary>> fetchCompanies() async {
    final cached = await _readCache();

    if (cached.isNotEmpty) {
      unawaited(_refresh());
      return cached;
    }

    final fresh = await _remote.fetchCompanies();
    await _writeCache(fresh);
    return fresh;
  }

  Future<void> _refresh() async {
    try {
      final fresh = await _remote.fetchCompanies();
      await _writeCache(fresh);
    } catch (_) {
      // Best-effort: the cached data already shown stays valid until the
      // next successful refresh.
    }
  }

  /// Explicit, user-triggered refresh (e.g. pull-to-refresh). Unlike
  /// [_refresh], errors are NOT swallowed — they propagate so the caller
  /// can show feedback (a "No Internet Connection" dialog).
  Future<void> refreshNow() async {
    final fresh = await _remote.fetchCompanies();
    await _writeCache(fresh);
  }

  /// Reactive read of the cache: emits a new list automatically whenever
  /// anything writes to cached_companies (the background refresh above, or
  /// [refreshNow]), so the UI updates itself mid-session without polling
  /// or a manual re-fetch.
  Stream<List<CompanySummary>> watchCompanies() {
    final query = _db.select(_db.cachedCompanies)..orderBy([(c) => OrderingTerm(expression: c.name)]);
    return query.watch().map(
          (rows) => [
            for (final row in rows)
              CompanySummary(
                id: row.id,
                code: row.code,
                name: row.name,
                gstNo: row.gstNo,
                panNo: row.panNo,
                station: row.station,
              ),
          ],
        );
  }

  Future<List<CompanySummary>> _readCache() async {
    final query = _db.select(_db.cachedCompanies)..orderBy([(c) => OrderingTerm(expression: c.name)]);
    final rows = await query.get();
    return [
      for (final row in rows)
        CompanySummary(
          id: row.id,
          code: row.code,
          name: row.name,
          gstNo: row.gstNo,
          panNo: row.panNo,
          station: row.station,
        ),
    ];
  }

  Future<void> _writeCache(List<CompanySummary> companies) {
    return _db.replaceCompanies([
      for (final company in companies)
        CachedCompaniesCompanion.insert(
          id: Value(company.id),
          code: company.code,
          name: company.name,
          gstNo: Value(company.gstNo),
          panNo: Value(company.panNo),
          station: Value(company.station),
        ),
    ]);
  }
}
