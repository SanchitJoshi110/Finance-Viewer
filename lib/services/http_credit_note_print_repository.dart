import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import '../models/credit_note_print_data.dart';
import 'credit_note_print_repository.dart';
import 'device_activation_store.dart';

/// Fetches credit note print data from the PHP test API
/// (credit_note_print.php) instead of connecting to SQL Server directly.
class HttpCreditNotePrintRepository implements CreditNotePrintRepository {
  @override
  Future<CreditNotePrintData> fetchCreditNotePrintData({
    required String financialYearSuffix,
    required String databaseName,
    required int scnoteId,
  }) async {
    final uri = Uri.parse('${ApiConfig.baseUrl}/credit_note_print.php').replace(
      queryParameters: {
        'host': DeviceActivationStore.instance.sqlServerHostOrThrow,
        'db': databaseName,
        'financial_year_suffix': financialYearSuffix,
        'scnote_id': '$scnoteId',
      },
    );

    final response = await http.get(uri).timeout(const Duration(seconds: 30));

    if (response.statusCode != 200) {
      throw Exception('Failed to load credit note (HTTP ${response.statusCode})');
    }

    final body = jsonDecode(response.body) as Map<String, dynamic>;
    if (body.containsKey('error')) {
      throw Exception(body['error'] as String);
    }

    return CreditNotePrintData.fromJson(body);
  }
}
