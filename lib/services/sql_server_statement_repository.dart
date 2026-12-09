import '../models/account_statement.dart';
import '../models/statement_entry.dart';
import 'sql_server_client.dart';
import 'statement_repository.dart';

/// Builds an AccountStatement straight from the SQL Server tables
/// (AccountMaster, AccountOpeningBalance + financial year suffix,
/// VoucherDetail + financial year suffix, e.g. VoucherDetail20262027).
/// Read-only: only ever issues SELECT statements via SqlServerClient.
class SqlServerStatementRepository implements StatementRepository {
  final _client = SqlServerClient.instance;

  @override
  Future<AccountStatement> fetchStatement({
    int accountId = 1,
    String financialYearSuffix = '20262027',
    required String databaseName,
    required DateTime from,
    required DateTime to,
    int? agentAccountId,
  }) async {
    // Table names can't be parameterized like query values, so validate
    // the suffix strictly before interpolating it (it only ever comes from
    // the app's own financial year selection, never free user input).
    if (!RegExp(r'^\d{8}$').hasMatch(financialYearSuffix)) {
      throw ArgumentError('Invalid financial year suffix: $financialYearSuffix');
    }
    final openingBalanceTable = 'AccountOpeningBalance$financialYearSuffix';
    final voucherDetailTable = 'VoucherDetail$financialYearSuffix';

    final fromStr = _formatDate(from);
    final toStr = _formatDate(to);

    final agentFilter = agentAccountId != null ? 'AND AgentID = @agentAccountId' : '';
    final accountRows = await _client.select(
      databaseName,
      '''SELECT AccountID, Ac_Head, AccountNo, Bank, Station,
                Address, BankAc
         FROM AccountMaster WHERE AccountID = @accountId $agentFilter''',
      {
        'accountId': accountId,
        'agentAccountId': ?agentAccountId,
      },
    );

    if (accountRows.isEmpty) {
      throw Exception('Account not found');
    }
    final account = accountRows.first;

    final openingRows = await _client.select(
      databaseName,
      '''SELECT OpeningBalance, DebitOrCredit
         FROM $openingBalanceTable WHERE AccountID = @accountId''',
      {'accountId': accountId},
    );

    final financialYearOpeningBalance = openingRows.isNotEmpty
        ? (openingRows.first['OpeningBalance'] as num).toDouble()
        : 0.0;
    // AccountOpeningBalance20262027.DebitOrCredit: 0 = Debit, 1 = Credit.
    final financialYearOpeningIsDebit = openingRows.isEmpty ||
        (openingRows.first['DebitOrCredit'] as num).toInt() == 0;

    // Carry forward every transaction dated before the selected period, so
    // changing the date range shows the running balance as of that date
    // rather than always the fixed financial-year opening balance.
    final priorRows = await _client.select(
      databaseName,
      '''SELECT
           SUM(CASE WHEN DC = 0 THEN Amount ELSE 0 END) AS PriorDebit,
           SUM(CASE WHEN DC = 1 THEN Amount ELSE 0 END) AS PriorCredit
         FROM $voucherDetailTable
         WHERE AccountID = @accountId AND fDate < @fromDate''',
      {'accountId': accountId, 'fromDate': fromStr},
    );
    final priorDebit = (priorRows.isNotEmpty ? priorRows.first['PriorDebit'] as num? : null)?.toDouble() ?? 0.0;
    final priorCredit = (priorRows.isNotEmpty ? priorRows.first['PriorCredit'] as num? : null)?.toDouble() ?? 0.0;

    final carriedSigned =
        (financialYearOpeningIsDebit ? financialYearOpeningBalance : -financialYearOpeningBalance) + priorDebit - priorCredit;
    final openingBalance = carriedSigned.abs();
    final openingIsDebit = carriedSigned >= 0;

    final voucherRows = await _client.select(
      databaseName,
      '''SELECT CONVERT(char(10), fDate, 120) AS fDate, fNar, Amount, DC
         FROM $voucherDetailTable
         WHERE AccountID = @accountId AND fDate BETWEEN @fromDate AND @toDate
         ORDER BY fDate ASC, BillNo ASC, fVID ASC, fSno ASC''',
      {'accountId': accountId, 'fromDate': fromStr, 'toDate': toStr},
    );

    var runningSigned = openingIsDebit ? openingBalance : -openingBalance;
    var totalDebit = openingIsDebit ? openingBalance : 0.0;
    var totalCredit = openingIsDebit ? 0.0 : openingBalance;
    final entries = <StatementEntry>[
      StatementEntry(
        date: from,
        particulars: 'Opening Balance\nBROUGHT FORWARD',
        amount: openingBalance,
        type: openingIsDebit ? EntryType.debit : EntryType.credit,
        runningBalance: openingBalance,
        runningBalanceType: openingIsDebit ? 'DR' : 'CR',
      ),
    ];

    for (final row in voucherRows) {
      final amount = (row['Amount'] as num).toDouble();
      // VoucherDetail20262027.DC: 0 = Debit, 1 = Credit.
      final isDebit = (row['DC'] as num).toInt() == 0;

      runningSigned += isDebit ? amount : -amount;
      if (isDebit) {
        totalDebit += amount;
      } else {
        totalCredit += amount;
      }

      entries.add(StatementEntry(
        date: DateTime.parse(row['fDate'] as String),
        particulars: (row['fNar'] as String?) ?? '',
        amount: amount,
        type: isDebit ? EntryType.debit : EntryType.credit,
        runningBalance: runningSigned.abs(),
        runningBalanceType: runningSigned >= 0 ? 'DR' : 'CR',
      ));
    }

    return AccountStatement(
      accountHolder: account['Ac_Head'] as String? ?? '',
      accountSubtitle: '${account['AccountNo'] ?? ''} / ${account['Station'] ?? ''}',
      periodFrom: from,
      periodTo: to,
      openingBalance: openingBalance,
      openingBalanceType: openingIsDebit ? 'DR' : 'CR',
      entries: entries,
      totalDebit: totalDebit,
      totalCredit: totalCredit,
      closingBalance: runningSigned.abs(),
      closingBalanceType: runningSigned >= 0 ? 'DR' : 'CR',
      address: account['Address'] as String? ?? '',
      station: account['Station'] as String? ?? '',
      ifscCode: account['AccountNo'] as String? ?? '',
      bankAccountNumber: account['BankAc'] as String? ?? '',
    );
  }

  String _formatDate(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '${date.year}-$month-$day';
  }
}
