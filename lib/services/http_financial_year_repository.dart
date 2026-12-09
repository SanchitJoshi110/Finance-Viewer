import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import '../models/financial_year_option.dart';
import 'financial_year_repository.dart';
import 'device_activation_store.dart';

/// Fetches financial years from the PHP test API (financial_years.php)
/// instead of connecting to SQL Server directly.
class HttpFinancialYearRepository implements FinancialYearRepository {
  @override
  Future<List<FinancialYearOption>> fetchFinancialYears(String databaseName) async {
    final uri = Uri.parse('${ApiConfig.baseUrl}/financial_years.php').replace(
      queryParameters: {
        'host': DeviceActivationStore.instance.sqlServerHostOrThrow,
        'db': databaseName,
      },
    );
    final response = await http.get(uri).timeout(const Duration(seconds: 30));

    if (response.statusCode != 200) {
      throw Exception('Failed to load financial years (HTTP ${response.statusCode})');
    }

    final body = jsonDecode(response.body);
    if (body is Map && body.containsKey('error')) {
      throw Exception(body['error'] as String);
    }

    final list = body as List<dynamic>;
    return [
      for (final item in list)
        FinancialYearOption(
          id: (item['id'] as num).toInt(),
          label: item['label'] as String? ?? '',
          dtFrom: DateTime.parse(item['dtFrom'] as String),
          dtTo: DateTime.parse(item['dtTo'] as String),
          isDefault: item['isDefault'] as bool? ?? false,
        ),
    ];
  }
}
