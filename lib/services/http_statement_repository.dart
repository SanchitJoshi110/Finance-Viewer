import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import '../models/account_statement.dart';
import '../models/statement_entry.dart';
import 'statement_repository.dart';
import 'device_activation_store.dart';

/// Fetches an AccountStatement from the PHP test API (statement.php)
/// instead of connecting to SQL Server directly.
class HttpStatementRepository implements StatementRepository {
  @override
  Future<AccountStatement> fetchStatement({
    int accountId = 1,
    String financialYearSuffix = '20262027',
    required String databaseName,
    required DateTime from,
    required DateTime to,
    int? agentAccountId,
  }) async {
    final uri = Uri.parse('${ApiConfig.baseUrl}/statement.php').replace(
      queryParameters: {
        'host': DeviceActivationStore.instance.sqlServerHostOrThrow,
        'db': databaseName,
        'account_id': '$accountId',
        'financial_year_suffix': financialYearSuffix,
        'from': _formatDate(from),
        'to': _formatDate(to),
        if (agentAccountId != null) 'agentId': '$agentAccountId',
      },
    );

    final response = await http.get(uri).timeout(const Duration(seconds: 30));

    if (response.statusCode != 200) {
      throw Exception('Failed to load statement (HTTP ${response.statusCode})');
    }

    final body = jsonDecode(response.body) as Map<String, dynamic>;
    if (body.containsKey('error')) {
      throw Exception(body['error'] as String);
    }

    final entriesJson = body['entries'] as List<dynamic>;

    return AccountStatement(
      accountHolder: body['accountHolder'] as String? ?? '',
      accountSubtitle: body['accountSubtitle'] as String? ?? '',
      periodFrom: from,
      periodTo: to,
      openingBalance: (body['openingBalance'] as num).toDouble(),
      openingBalanceType: body['openingBalanceType'] as String? ?? 'DR',
      entries: [
        for (final item in entriesJson)
          StatementEntry(
            date: DateTime.parse(item['date'] as String),
            particulars: item['particulars'] as String? ?? '',
            amount: (item['amount'] as num).toDouble(),
            type: (item['type'] as String) == 'D' ? EntryType.debit : EntryType.credit,
            runningBalance: (item['runningBalance'] as num).toDouble(),
            runningBalanceType: item['runningBalanceType'] as String? ?? 'DR',
          ),
      ],
      totalDebit: (body['totalDebit'] as num).toDouble(),
      totalCredit: (body['totalCredit'] as num).toDouble(),
      closingBalance: (body['closingBalance'] as num).toDouble(),
      closingBalanceType: body['closingBalanceType'] as String? ?? 'DR',
      address: body['address'] as String? ?? '',
      station: body['station'] as String? ?? '',
      ifscCode: body['ifscCode'] as String? ?? '',
      bankAccountNumber: body['bankAccountNumber'] as String? ?? '',
    );
  }

  String _formatDate(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '${date.year}-$month-$day';
  }
}
