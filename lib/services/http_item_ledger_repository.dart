import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import '../models/item_ledger_entry.dart';
import '../models/item_stock_ledger.dart';
import 'device_activation_store.dart';
import 'item_ledger_repository.dart';

/// Fetches an item's stock ledger from the PHP test API (item_ledger.php)
/// instead of connecting to SQL Server directly.
class HttpItemLedgerRepository implements ItemLedgerRepository {
  @override
  Future<ItemStockLedger> fetchItemLedger({
    required int itemId,
    required String financialYearSuffix,
    required String databaseName,
    required DateTime from,
    required DateTime to,
  }) async {
    final uri = Uri.parse('${ApiConfig.baseUrl}/item_ledger.php').replace(
      queryParameters: {
        'host': DeviceActivationStore.instance.sqlServerHostOrThrow,
        'db': databaseName,
        'item_id': '$itemId',
        'financial_year_suffix': financialYearSuffix,
        'from': _formatDate(from),
        'to': _formatDate(to),
      },
    );

    final response = await http.get(uri).timeout(const Duration(seconds: 30));

    if (response.statusCode != 200) {
      throw Exception('Failed to load item ledger (HTTP ${response.statusCode})');
    }

    final body = jsonDecode(response.body) as Map<String, dynamic>;
    if (body.containsKey('error')) {
      throw Exception(body['error'] as String);
    }

    final entriesJson = body['entries'] as List<dynamic>;

    return ItemStockLedger(
      openingBalance: (body['openingBalance'] as num).toDouble(),
      openingDate: DateTime.parse(body['openingDate'] as String),
      entries: [
        for (final item in entriesJson)
          ItemLedgerEntry(
            date: DateTime.parse(item['date'] as String),
            narration: item['narration'] as String? ?? '',
            quantity: (item['quantity'] as num).toDouble(),
            balance: (item['balance'] as num).toDouble(),
          ),
      ],
    );
  }

  String _formatDate(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '${date.year}-$month-$day';
  }
}
