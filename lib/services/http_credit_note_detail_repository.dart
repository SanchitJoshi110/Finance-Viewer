import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import '../models/bill_detail_item.dart';
import 'credit_note_detail_repository.dart';
import 'device_activation_store.dart';

/// Fetches a credit note's line items from the PHP test API
/// (credit_note_detail.php) instead of connecting to SQL Server directly.
class HttpCreditNoteDetailRepository implements CreditNoteDetailRepository {
  @override
  Future<List<BillDetailItem>> fetchCreditNoteDetail({
    required String financialYearSuffix,
    required String databaseName,
    required int scnoteId,
  }) async {
    final uri = Uri.parse('${ApiConfig.baseUrl}/credit_note_detail.php').replace(
      queryParameters: {
        'host': DeviceActivationStore.instance.sqlServerHostOrThrow,
        'db': databaseName,
        'financial_year_suffix': financialYearSuffix,
        'scnote_id': '$scnoteId',
      },
    );

    final response = await http.get(uri).timeout(const Duration(seconds: 30));

    if (response.statusCode != 200) {
      throw Exception('Failed to load credit note detail (HTTP ${response.statusCode})');
    }

    final body = jsonDecode(response.body) as Map<String, dynamic>;
    if (body.containsKey('error')) {
      throw Exception(body['error'] as String);
    }

    final itemsJson = body['items'] as List<dynamic>;

    return [
      for (final item in itemsJson)
        BillDetailItem(
          srNo: item['srNo'] as int? ?? 0,
          description: item['description'] as String? ?? '',
          hsnCode: item['hsnCode'] as String? ?? '',
          qnty: (item['qnty'] as num).toDouble(),
          unit: item['unit'] as String? ?? '',
          basicRate: (item['basicRate'] as num).toDouble(),
          discPer1: (item['discPer1'] as num).toDouble(),
          rate: (item['rate'] as num).toDouble(),
          gstPer: (item['gstPer'] as num).toDouble(),
          discPer2: (item['discPer2'] as num).toDouble(),
          amount: (item['amount'] as num).toDouble(),
        ),
    ];
  }
}
