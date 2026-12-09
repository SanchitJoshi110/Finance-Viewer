import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import '../state/scan_cart_controller.dart';
import 'device_activation_store.dart';
import 'scanned_item_submission_repository.dart';

/// Posts the scanned cart lines to the PHP test API
/// (submit_scanned_items.php) instead of connecting to SQL Server
/// directly.
class HttpScannedItemSubmissionRepository implements ScannedItemSubmissionRepository {
  @override
  Future<void> submitScannedItems({
    required String databaseName,
    required String financialYearSuffix,
    required int accountId,
    required List<ScannedCartLine> items,
  }) async {
    final uri = Uri.parse('${ApiConfig.baseUrl}/submit_scanned_items.php').replace(
      queryParameters: {
        'host': DeviceActivationStore.instance.sqlServerHostOrThrow,
        'db': databaseName,
      },
    );

    final response = await http
        .post(
          uri,
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'financial_year_suffix': financialYearSuffix,
            'account_id': accountId,
            'items': [
              for (final line in items)
                {
                  'itemId': line.itemId,
                  'itemName': line.itemName,
                  'quantity': line.quantity,
                  'unitId': line.unitId,
                },
            ],
          }),
        )
        .timeout(const Duration(seconds: 30));

    if (response.statusCode != 200) {
      throw Exception('Failed to submit items (HTTP ${response.statusCode})');
    }

    final body = jsonDecode(response.body) as Map<String, dynamic>;
    if (body.containsKey('error')) {
      throw Exception(body['error'] as String);
    }
  }
}
