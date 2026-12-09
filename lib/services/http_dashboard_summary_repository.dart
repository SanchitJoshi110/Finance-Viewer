import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import '../models/dashboard_summary.dart';
import 'dashboard_summary_repository.dart';
import 'device_activation_store.dart';

/// Fetches the Home dashboard's aggregates from the PHP test API
/// (dashboard_summary.php) instead of connecting to SQL Server directly.
class HttpDashboardSummaryRepository implements DashboardSummaryRepository {
  @override
  Future<DashboardSummary> fetchDashboardSummary({
    required String financialYearSuffix,
    required String databaseName,
    required DateTime financialYearStart,
    required DateTime asOf,
    int? agentAccountId,
  }) async {
    final uri = Uri.parse('${ApiConfig.baseUrl}/dashboard_summary.php').replace(
      queryParameters: {
        'host': DeviceActivationStore.instance.sqlServerHostOrThrow,
        'db': databaseName,
        'financial_year_suffix': financialYearSuffix,
        'fy_start': _formatDate(financialYearStart),
        'as_of': _formatDate(asOf),
        if (agentAccountId != null) 'agentId': '$agentAccountId',
      },
    );

    final response = await http.get(uri).timeout(const Duration(seconds: 30));

    if (response.statusCode != 200) {
      throw Exception('Failed to load dashboard summary (HTTP ${response.statusCode})');
    }

    final body = jsonDecode(response.body) as Map<String, dynamic>;
    if (body.containsKey('error')) {
      throw Exception(body['error'] as String);
    }

    return DashboardSummary.fromJson(body);
  }

  String _formatDate(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '${date.year}-$month-$day';
  }
}
