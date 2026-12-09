/// One stock movement row for an item — BillDetailInfo, per-year suffixed,
/// filtered by ItemID. [quantity] is signed (positive = received, negative
/// = issued, from FIR); [balance] is the running total after this row —
/// see api_sqlserver/item_ledger.php.
class ItemLedgerEntry {
  final DateTime date;
  final String narration;
  final double quantity;
  final double balance;

  const ItemLedgerEntry({
    required this.date,
    required this.narration,
    required this.quantity,
    required this.balance,
  });
}
