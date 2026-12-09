import '../models/scanned_item.dart';

/// Resolves a scanned QR/barcode's raw text to an ItemMaster row. Lets the
/// scanner screen be tested with a fake implementation instead of making a
/// real SQL Server connection.
abstract class ItemLookupRepository {
  /// Returns null when no ItemMaster row has this BarCode.
  Future<ScannedItem?> fetchItemByBarcode({
    required String databaseName,
    required String barcode,
  });
}
