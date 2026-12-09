import 'package:drift/drift.dart';

import 'connection/connection.dart';

part 'app_database.g.dart';

/// Cached copy of the fYear table (see lib/models/financial_year_option.dart).
/// Scoped by [companyCode] (CmpData.CompCode) — each firm has its own
/// fYear rows in its own database, so the cache must keep them separate
/// (composite primary key) rather than one global unscoped set.
class CachedFinancialYears extends Table {
  TextColumn get companyCode => text()();
  IntColumn get id => integer()();
  TextColumn get label => text()();
  DateTimeColumn get dtFrom => dateTime()();
  DateTimeColumn get dtTo => dateTime()();
  BoolColumn get isDefaultYear => boolean()();

  @override
  Set<Column> get primaryKey => {companyCode, id};
}

/// Cached copy of AccountMaster (see lib/models/account_summary.dart).
/// Scoped by [companyCode] — see CachedFinancialYears.
class CachedAccounts extends Table {
  TextColumn get companyCode => text()();
  IntColumn get id => integer()();
  TextColumn get name => text()();
  TextColumn get altCode => text().nullable()();
  TextColumn get gstNo => text().nullable()();

  @override
  Set<Column> get primaryKey => {companyCode, id};
}

/// Cached copy of the Company database's CmpData table (see
/// lib/models/company_summary.dart). Not company-scoped — this IS the
/// top-level firm list itself, always the same regardless of which firm
/// is later selected.
class CachedCompanies extends Table {
  IntColumn get id => integer()();
  TextColumn get code => text()();
  TextColumn get name => text()();
  TextColumn get gstNo => text().nullable()();
  TextColumn get panNo => text().nullable()();
  TextColumn get station => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Local cache for the tables identified as worth caching: Companies/FYear
/// (quick startup) and AccountMaster (large, slow over mobile networks).
/// Everything else keeps going straight to the live backend — see the
/// project's caching-strategy discussion (docs/project_file_index.txt has
/// the file-level history).
@DriftDatabase(tables: [CachedCompanies, CachedFinancialYears, CachedAccounts])
class AppDatabase extends _$AppDatabase {
  AppDatabase._() : super(openConnection());

  /// Shared instance — one connection for the whole app, not one per
  /// repository/screen.
  static final AppDatabase instance = AppDatabase._();

  @override
  int get schemaVersion => 4;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) => m.createAll(),
        onUpgrade: (m, from, to) async {
          if (from < 2) {
            // v1 had no company scoping and no CachedCompanies table.
            // Pure cache data (re-fetched from the backend on next use),
            // so a destructive rebuild is safe — no user data involved.
            await m.deleteTable('cached_financial_years');
            await m.deleteTable('cached_accounts');
            await m.createTable(cachedFinancialYears);
            await m.createTable(cachedAccounts);
            await m.createTable(cachedCompanies);
          }
          if (from < 3) {
            // v2's CachedCompanies had no panNo column — pure cache data,
            // re-fetched from the backend on next use. Guarded because a
            // migration interrupted right after the ALTER succeeds (app
            // killed/crashed before the new schema version is persisted)
            // retries this same step on next launch — the column already
            // existing is the desired end state, not a real failure.
            try {
              await m.addColumn(cachedCompanies, cachedCompanies.panNo);
            } catch (e) {
              // NativeDatabase.createInBackground runs SQLite on a
              // separate isolate — exceptions crossing that boundary
              // don't reliably keep their exact SqliteException type, so
              // this matches on the message instead of `on SqliteException`.
              if (!e.toString().contains('duplicate column name')) rethrow;
            }
          }
          if (from < 4) {
            // v3's CachedCompanies had no station column — pure cache
            // data, re-fetched from the backend on next use. Same
            // interrupted-migration retry guard as the panNo step above.
            try {
              await m.addColumn(cachedCompanies, cachedCompanies.station);
            } catch (e) {
              if (!e.toString().contains('duplicate column name')) rethrow;
            }
          }
        },
      );

  /// Overwrites the cached financial-year list for [companyCode] atomically
  /// — other companies' cached rows are left untouched, so switching firms
  /// and back doesn't force a slow re-fetch for a firm already cached.
  Future<void> replaceFinancialYears(String companyCode, List<CachedFinancialYearsCompanion> rows) {
    return transaction(() async {
      await (delete(cachedFinancialYears)..where((t) => t.companyCode.equals(companyCode))).go();
      if (rows.isNotEmpty) {
        await batch((b) => b.insertAll(cachedFinancialYears, rows));
      }
    });
  }

  /// Overwrites the cached account list for [companyCode] atomically — see
  /// [replaceFinancialYears].
  Future<void> replaceAccounts(String companyCode, List<CachedAccountsCompanion> rows) {
    return transaction(() async {
      await (delete(cachedAccounts)..where((t) => t.companyCode.equals(companyCode))).go();
      if (rows.isNotEmpty) {
        await batch((b) => b.insertAll(cachedAccounts, rows));
      }
    });
  }

  /// Overwrites the entire cached firm list atomically (not company-scoped
  /// — this is the top-level list itself).
  Future<void> replaceCompanies(List<CachedCompaniesCompanion> rows) {
    return transaction(() async {
      await delete(cachedCompanies).go();
      if (rows.isNotEmpty) {
        await batch((b) => b.insertAll(cachedCompanies, rows));
      }
    });
  }
}
