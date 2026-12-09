import 'item_lookup_repository.dart';
import '../state/scan_cart_controller.dart';

/// Shared by ScannerScreen (native live scan) and WebImageScannerScreen
/// (web static-image fallback): looks up a raw scanned/decoded barcode
/// string and adds it to the cart. Returns a user-facing error message
/// on failure (lookup error or unrecognized code), or null on success
/// (caller is then responsible for haptic feedback + popping).
Future<String?> resolveScannedBarcode({
  required ItemLookupRepository repository,
  required ScanCartController cart,
  required String databaseName,
  required String rawValue,
}) async {
  try {
    final scannedItem = await repository.fetchItemByBarcode(
      databaseName: databaseName,
      barcode: rawValue,
    );
    if (scannedItem == null) {
      return 'Unrecognized code. Try scanning again.';
    }
    cart.addScannedItem(scannedItem.itemId, scannedItem.itemName, scannedItem.unitId);
    return null;
  } catch (_) {
    return 'Could not look up item. Check your connection and try again.';
  }
}
