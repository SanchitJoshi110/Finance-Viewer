import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import '../models/stock_item.dart';
import 'device_activation_store.dart';
import 'stock_repository.dart';

/// Fetches the item catalog from the PHP test API (items.php) instead of
/// connecting to SQL Server directly.
class HttpStockRepository implements StockRepository {
  @override
  Future<List<StockItem>> fetchStockItems({
    required String databaseName,
    required int limit,
    required int offset,
    String search = '',
  }) async {
    final uri = Uri.parse('${ApiConfig.baseUrl}/items.php').replace(
      queryParameters: {
        'host': DeviceActivationStore.instance.sqlServerHostOrThrow,
        'db': databaseName,
        'limit': '$limit',
        'offset': '$offset',
        if (search.isNotEmpty) 'search': search,
      },
    );

    final response = await http.get(uri).timeout(const Duration(seconds: 30));

    if (response.statusCode != 200) {
      throw Exception('Failed to load stock items (HTTP ${response.statusCode})');
    }

    final body = jsonDecode(response.body) as Map<String, dynamic>;
    if (body.containsKey('error')) {
      throw Exception(body['error'] as String);
    }

    final itemsJson = body['items'] as List<dynamic>;

    return [
      for (final item in itemsJson)
        StockItem(
          itemId: item['itemId'] as int? ?? 0,
          altCode: item['altCode'] as String? ?? '',
          description: item['description'] as String? ?? '',
          size: item['size'] as String? ?? '',
          unit: item['unit'] as String? ?? '',
        ),
    ];
  }
}
