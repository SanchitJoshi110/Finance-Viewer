/// One row of the closing stock list — ItemMaster joined with UnitMaster,
/// plus a computed closing balance (ItemOpeningBalance + net
/// Receive-minus-Issue movement for the selected financial year) — see
/// api_sqlserver/closing_stock.php.
class ClosingStockItem {
  final int itemId;
  final String altCode;
  final String description;
  final String size;
  final String unit;
  final String hsnCode;
  final double balance;

  const ClosingStockItem({
    required this.itemId,
    required this.altCode,
    required this.description,
    required this.size,
    required this.unit,
    required this.hsnCode,
    required this.balance,
  });
}
