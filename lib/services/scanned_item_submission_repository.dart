import '../state/scan_cart_controller.dart';

/// Saves the Scan Stock cart's lines to PLDetail&lt;FY&gt; (see
/// api_sqlserver/submit_scanned_items.php). Lets the Cart screen be
/// tested with a fake implementation instead of making a real SQL
/// Server connection.
abstract class ScannedItemSubmissionRepository {
  Future<void> submitScannedItems({
    required String databaseName,
    required String financialYearSuffix,
    required int accountId,
    required List<ScannedCartLine> items,
  });
}
