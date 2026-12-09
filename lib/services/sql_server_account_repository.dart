import '../models/account_summary.dart';
import 'account_repository.dart';
import 'sql_server_client.dart';

/// Fetches ledger accounts directly from AccountMaster, alphabetically by
/// name. Read-only: only ever issues SELECT statements via SqlServerClient.
///
/// Fetched in pages rather than one large query: a single response
/// spanning multiple TDS packets trips a stream-reading bug in the
/// pure-Dart `mssql` client ("Bad state: TDS stream ended unexpectedly"),
/// confirmed to start somewhere around 100-125 rows for this table. If a
/// page still fails, it's retried at the same offset with a smaller page
/// size until it succeeds — every row is fetched exactly once, none
/// skipped, regardless of how small a page has to shrink to.
class SqlServerAccountRepository implements AccountRepository {
  final _client = SqlServerClient.instance;

  static const _pageSize = 40;

  @override
  Future<List<AccountSummary>> fetchAccounts(String databaseName, {int? agentAccountId}) async {
    final accounts = <AccountSummary>[];
    var offset = 0;

    while (true) {
      final rows = await _fetchPage(databaseName, offset, _pageSize, agentAccountId);
      if (rows.isEmpty) break;

      accounts.addAll(rows.map(_toAccountSummary));
      offset += rows.length;
    }

    return accounts;
  }

  Future<List<Map<String, dynamic>>> _fetchPage(
    String databaseName,
    int offset,
    int pageSize,
    int? agentAccountId,
  ) async {
    var size = pageSize;
    final agentFilter = agentAccountId != null ? 'AND AgentID = @agentAccountId' : '';
    while (true) {
      try {
        return await _client.select(
          databaseName,
          '''SELECT AccountID, Ac_Head, AltCode, PartyGstNo
             FROM AccountMaster
             WHERE Ac_Head IS NOT NULL AND LTRIM(RTRIM(Ac_Head)) <> ''
             $agentFilter
             ORDER BY Ac_Head ASC
             OFFSET @offset ROWS FETCH NEXT @pageSize ROWS ONLY''',
          {
            'offset': offset,
            'pageSize': size,
            'agentAccountId': ?agentAccountId,
          },
        );
      } catch (_) {
        if (size <= 1) rethrow;
        size = (size / 2).ceil();
      }
    }
  }

  AccountSummary _toAccountSummary(Map<String, dynamic> row) {
    return AccountSummary(
      id: (row['AccountID'] as num).toInt(),
      name: (row['Ac_Head'] as String).trim(),
      altCode: (row['AltCode'] as String?)?.trim(),
      gstNo: (row['PartyGstNo'] as String?)?.trim(),
    );
  }
}
