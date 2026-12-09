import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import '../models/trial_balance.dart';
import '../models/trial_balance_row.dart';
import 'device_activation_store.dart';
import 'trial_balance_repository.dart';

/// Fetches the trial balance from the PHP test API (trial_balance.php)
/// instead of connecting to SQL Server directly.
class HttpTrialBalanceRepository implements TrialBalanceRepository {
  @override
  Future<TrialBalance> fetchTrialBalance({
    required String financialYearSuffix,
    required String databaseName,
    required DateTime from,
    required DateTime to,
    int? agentAccountId,
  }) async {
    final uri = Uri.parse('${ApiConfig.baseUrl}/trial_balance.php').replace(
      queryParameters: {
        'host': DeviceActivationStore.instance.sqlServerHostOrThrow,
        'db': databaseName,
        'financial_year_suffix': financialYearSuffix,
        'from': _formatDate(from),
        'to': _formatDate(to),
        if (agentAccountId != null) 'agentId': '$agentAccountId',
      },
    );

    final response = await http.get(uri).timeout(const Duration(seconds: 30));

    if (response.statusCode != 200) {
      throw Exception('Failed to load trial balance (HTTP ${response.statusCode})');
    }

    final body = jsonDecode(response.body) as Map<String, dynamic>;
    if (body.containsKey('error')) {
      throw Exception(body['error'] as String);
    }

    final rowsJson = body['rows'] as List<dynamic>;

    return TrialBalance(
      rows: [
        for (final item in rowsJson)
          TrialBalanceRow(
            accountId: item['accountId'] as int? ?? 0,
            accountName: item['accountName'] as String? ?? '',
            station: item['station'] as String? ?? '',
            debit: (item['debit'] as num).toDouble(),
            credit: (item['credit'] as num).toDouble(),
          ),
      ],
      totalDebit: (body['totalDebit'] as num).toDouble(),
      totalCredit: (body['totalCredit'] as num).toDouble(),
    );
  }

  String _formatDate(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '${date.year}-$month-$day';
  }
}
