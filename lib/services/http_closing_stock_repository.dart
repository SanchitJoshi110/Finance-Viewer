import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import '../models/closing_stock_item.dart';
import 'closing_stock_repository.dart';
import 'device_activation_store.dart';

/// Fetches the closing stock list from the PHP test API
/// (closing_stock.php) instead of connecting to SQL Server directly.
class HttpClosingStockRepository implements ClosingStockRepository {
  @override
  Future<List<ClosingStockItem>> fetchClosingStock({
    required String databaseName,
    required String financialYearSuffix,
    required int limit,
    required int offset,
    String search = '',
  }) async {
    final uri = Uri.parse('${ApiConfig.baseUrl}/closing_stock.php').replace(
      queryParameters: {
        'host': DeviceActivationStore.instance.sqlServerHostOrThrow,
        'db': databaseName,
        'financial_year_suffix': financialYearSuffix,
        'limit': '$limit',
        'offset': '$offset',
        if (search.isNotEmpty) 'search': search,
      },
    );

    final response = await http.get(uri).timeout(const Duration(seconds: 30));

    if (response.statusCode != 200) {
      throw Exception('Failed to load closing stock (HTTP ${response.statusCode})');
    }

    final body = jsonDecode(response.body) as Map<String, dynamic>;
    if (body.containsKey('error')) {
      throw Exception(body['error'] as String);
    }

    final itemsJson = body['items'] as List<dynamic>;

    return [
      for (final item in itemsJson)
        ClosingStockItem(
          itemId: item['itemId'] as int? ?? 0,
          altCode: item['altCode'] as String? ?? '',
          description: item['description'] as String? ?? '',
          size: item['size'] as String? ?? '',
          unit: item['unit'] as String? ?? '',
          hsnCode: item['hsnCode'] as String? ?? '',
          balance: (item['balance'] as num).toDouble(),
        ),
    ];
  }
}
