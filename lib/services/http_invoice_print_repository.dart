import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import '../models/invoice_print_data.dart';
import 'device_activation_store.dart';
import 'invoice_print_repository.dart';

/// Fetches invoice print data from the PHP test API (invoice_print.php)
/// instead of connecting to SQL Server directly.
class HttpInvoicePrintRepository implements InvoicePrintRepository {
  @override
  Future<InvoicePrintData> fetchInvoicePrintData({
    required String financialYearSuffix,
    required String databaseName,
    required int billId,
  }) async {
    final uri = Uri.parse('${ApiConfig.baseUrl}/invoice_print.php').replace(
      queryParameters: {
        'host': DeviceActivationStore.instance.sqlServerHostOrThrow,
        'db': databaseName,
        'financial_year_suffix': financialYearSuffix,
        'bill_id': '$billId',
      },
    );

    final response = await http.get(uri).timeout(const Duration(seconds: 30));

    if (response.statusCode != 200) {
      throw Exception('Failed to load invoice (HTTP ${response.statusCode})');
    }

    final body = jsonDecode(response.body) as Map<String, dynamic>;
    if (body.containsKey('error')) {
      throw Exception(body['error'] as String);
    }

    return InvoicePrintData.fromJson(body);
  }
}
