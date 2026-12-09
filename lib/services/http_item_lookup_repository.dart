import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import '../models/scanned_item.dart';
import 'device_activation_store.dart';
import 'item_lookup_repository.dart';

/// Fetches the scanned item from the PHP test API (item_by_barcode.php)
/// instead of connecting to SQL Server directly.
class HttpItemLookupRepository implements ItemLookupRepository {
  @override
  Future<ScannedItem?> fetchItemByBarcode({
    required String databaseName,
    required String barcode,
  }) async {
    final uri = Uri.parse('${ApiConfig.baseUrl}/item_by_barcode.php').replace(
      queryParameters: {
        'host': DeviceActivationStore.instance.sqlServerHostOrThrow,
        'db': databaseName,
        'barcode': barcode,
      },
    );

    final response = await http.get(uri).timeout(const Duration(seconds: 30));

    if (response.statusCode != 200) {
      throw Exception('Failed to look up scanned item (HTTP ${response.statusCode})');
    }

    final body = jsonDecode(response.body) as Map<String, dynamic>;
    if (body.containsKey('error')) {
      throw Exception(body['error'] as String);
    }

    final itemJson = body['item'] as Map<String, dynamic>?;
    if (itemJson == null) return null;

    return ScannedItem(
      itemId: itemJson['itemId'] as int? ?? 0,
      itemName: itemJson['itemName'] as String? ?? '',
      unitId: itemJson['unitId'] as int?,
    );
  }
}
