import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import '../models/invoice.dart';
import 'device_activation_store.dart';
import 'invoice_repository.dart';

/// Fetches the company-wide credit note register from the PHP test API
/// (credit_notes.php, SCNMainInfo\<FY\>) instead of connecting to SQL Server
/// directly. Implements InvoiceRepository so InvoicesScreen can be reused
/// unchanged for Credit Notes (see InvoicesScreen.isCreditNote) — a credit
/// note's SCNOTEID is carried as Invoice.billId.
class HttpCreditNoteRepository implements InvoiceRepository {
  @override
  Future<List<Invoice>> fetchInvoices({
    required String financialYearSuffix,
    required String databaseName,
    required DateTime from,
    required DateTime to,
    int? agentAccountId,
  }) async {
    final uri = Uri.parse('${ApiConfig.baseUrl}/credit_notes.php').replace(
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
      throw Exception('Failed to load credit notes (HTTP ${response.statusCode})');
    }

    final body = jsonDecode(response.body) as Map<String, dynamic>;
    if (body.containsKey('error')) {
      throw Exception(body['error'] as String);
    }

    final billsJson = body['bills'] as List<dynamic>;

    return [
      for (final item in billsJson)
        Invoice(
          billId: item['billId'] as int? ?? 0,
          billNo: item['billNo'] as String? ?? '',
          date: DateTime.parse(item['date'] as String),
          partyName: item['partyName'] as String? ?? '',
          accountId: item['accountId'] as int?,
          terms: item['terms'] as String? ?? '',
          series: item['series'] as String? ?? '',
          station: item['station'] as String? ?? '',
          address: item['address'] as String? ?? '',
          amount: (item['amount'] as num).toDouble(),
        ),
    ];
  }

  String _formatDate(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '${date.year}-$month-$day';
  }
}
