/// The ItemMaster row matched by a scanned barcode — see
/// api_sqlserver/item_by_barcode.php.
class ScannedItem {
  final int itemId;
  final String itemName;
  final int? unitId;

  const ScannedItem({required this.itemId, required this.itemName, this.unitId});
}
