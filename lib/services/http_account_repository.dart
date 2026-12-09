import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import '../models/account_summary.dart';
import 'account_repository.dart';
import 'device_activation_store.dart';

/// Fetches the account list from the PHP test API (accounts.php) instead
/// of connecting to SQL Server directly.
class HttpAccountRepository implements AccountRepository {
  @override
  Future<List<AccountSummary>> fetchAccounts(String databaseName, {int? agentAccountId}) async {
    final uri = Uri.parse('${ApiConfig.baseUrl}/accounts.php').replace(
      queryParameters: {
        'host': DeviceActivationStore.instance.sqlServerHostOrThrow,
        'db': databaseName,
        if (agentAccountId != null) 'agentId': '$agentAccountId',
      },
    );
    final response = await http.get(uri).timeout(const Duration(seconds: 30));

    if (response.statusCode != 200) {
      throw Exception('Failed to load accounts (HTTP ${response.statusCode})');
    }

    final body = jsonDecode(response.body);
    if (body is Map && body.containsKey('error')) {
      throw Exception(body['error'] as String);
    }

    final list = body as List<dynamic>;
    return [
      for (final item in list)
        AccountSummary(
          id: (item['id'] as num).toInt(),
          name: item['name'] as String? ?? '',
          altCode: item['altCode'] as String?,
          gstNo: item['gstNo'] as String?,
        ),
    ];
  }
}
