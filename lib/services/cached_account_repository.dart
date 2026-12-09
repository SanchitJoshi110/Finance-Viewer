import 'dart:async';
import 'package:drift/drift.dart';
import '../database/app_database.dart';
import '../models/account_summary.dart';
import 'account_repository.dart';

/// Stale-while-revalidate cache over another AccountRepository (the
/// "remote" source — HTTP API or direct SQL Server): if a cached copy
/// exists, it's returned immediately (this is the ~1800-row AccountMaster
/// table — the slow one over mobile networks), while a full refresh runs
/// in the background and overwrites the cache for next time. If the
/// cache is empty (first run), it waits on the remote fetch directly and
/// seeds the cache from it.
///
/// Scoped per [databaseName] (the selected firm's CompCode).
class CachedAccountRepository implements AccountRepository {
  final AccountRepository _remote;
  final AppDatabase _db;

  CachedAccountRepository({
    required AccountRepository remote,
    required AppDatabase database,
  })  : _remote = remote,
        _db = database;

  // agentAccountId is intentionally not accepted here (this repository is
  // only ever constructed for a non-agent device — see
  // AccountSelectionScreen, which bypasses this cache entirely for an
  // Agent device instead) but still declared to satisfy AccountRepository.
  @override
  Future<List<AccountSummary>> fetchAccounts(String databaseName, {int? agentAccountId}) async {
    final cached = await _readCache(databaseName);

    if (cached.isNotEmpty) {
      unawaited(_refresh(databaseName));
      return cached;
    }

    final fresh = await _remote.fetchAccounts(databaseName);
    await _writeCache(databaseName, fresh);
    return fresh;
  }

  Future<void> _refresh(String databaseName) async {
    try {
      final fresh = await _remote.fetchAccounts(databaseName);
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
    final fresh = await _remote.fetchAccounts(databaseName);
    await _writeCache(databaseName, fresh);
  }

  /// Reactive read of the cache for [databaseName]: emits a new list
  /// automatically whenever anything writes to cached_accounts (the
  /// background refresh above, or [refreshNow]), so the UI updates itself
  /// mid-session without polling or a manual re-fetch.
  Stream<List<AccountSummary>> watchAccounts(String databaseName) {
    final query = _db.select(_db.cachedAccounts)
      ..where((t) => t.companyCode.equals(databaseName))
      ..orderBy([(a) => OrderingTerm(expression: a.name)]);
    return query.watch().map(
          (rows) => [
            for (final row in rows)
              AccountSummary(
                id: row.id,
                name: row.name,
                altCode: row.altCode,
                gstNo: row.gstNo,
              ),
          ],
        );
  }

  Future<List<AccountSummary>> _readCache(String databaseName) async {
    final query = _db.select(_db.cachedAccounts)
      ..where((t) => t.companyCode.equals(databaseName))
      ..orderBy([(a) => OrderingTerm(expression: a.name)]);
    final rows = await query.get();
    return [
      for (final row in rows)
        AccountSummary(
          id: row.id,
          name: row.name,
          altCode: row.altCode,
          gstNo: row.gstNo,
        ),
    ];
  }

  Future<void> _writeCache(String databaseName, List<AccountSummary> accounts) {
    return _db.replaceAccounts(databaseName, [
      for (final account in accounts)
        CachedAccountsCompanion.insert(
          companyCode: databaseName,
          id: account.id,
          name: account.name,
          altCode: Value(account.altCode),
          gstNo: Value(account.gstNo),
        ),
    ]);
  }
}
