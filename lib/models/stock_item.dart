/// One row from the item catalog — ItemMaster joined with UnitMaster for
/// the unit's display text — see api_sqlserver/items.php.
class StockItem {
  final int itemId;
  final String altCode;
  final String description;
  final String size;
  final String unit;

  const StockItem({
    required this.itemId,
    required this.altCode,
    required this.description,
    required this.size,
    required this.unit,
  });
}
