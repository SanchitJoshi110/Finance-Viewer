import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import '../models/company_summary.dart';
import 'company_repository.dart';
import 'device_activation_store.dart';

/// Fetches the firm list from the PHP API (companies.php) instead of
/// connecting to SQL Server directly.
class HttpCompanyRepository implements CompanyRepository {
  @override
  Future<List<CompanySummary>> fetchCompanies() async {
    final uri = Uri.parse('${ApiConfig.baseUrl}/companies.php').replace(
      queryParameters: {'host': DeviceActivationStore.instance.sqlServerHostOrThrow},
    );
    final response = await http.get(uri).timeout(const Duration(seconds: 30));

    if (response.statusCode != 200) {
      throw Exception('Failed to load companies (HTTP ${response.statusCode})');
    }

    final body = jsonDecode(response.body);
    if (body is Map && body.containsKey('error')) {
      throw Exception(body['error'] as String);
    }

    final list = body as List<dynamic>;
    return [
      for (final item in list)
        CompanySummary(
          id: (item['id'] as num).toInt(),
          code: item['code'] as String? ?? '',
          name: item['name'] as String? ?? '',
          gstNo: item['gstNo'] as String?,
          panNo: item['panNo'] as String?,
          station: item['station'] as String?,
        ),
    ];
  }
}
