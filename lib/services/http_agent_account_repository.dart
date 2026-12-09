import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import 'agent_account_repository.dart';
import 'device_activation_store.dart';

/// Fetches the Agent phone->AccountID resolution from the PHP test API
/// (agent_lookup.php).
class HttpAgentAccountRepository implements AgentAccountRepository {
  @override
  Future<int?> resolveAccountId({
    required String databaseName,
    required String phone,
  }) async {
    final uri = Uri.parse('${ApiConfig.baseUrl}/agent_lookup.php').replace(
      queryParameters: {
        'host': DeviceActivationStore.instance.sqlServerHostOrThrow,
        'db': databaseName,
        'phone': phone,
      },
    );
    final response = await http.get(uri).timeout(const Duration(seconds: 30));

    if (response.statusCode != 200) {
      throw Exception('Failed to look up agent account (HTTP ${response.statusCode})');
    }

    final body = jsonDecode(response.body) as Map<String, dynamic>;
    if (body.containsKey('error')) {
      throw Exception(body['error'] as String);
    }

    final accountId = body['accountId'];
    return accountId == null ? null : (accountId as num).toInt();
  }
}
