import 'item_ledger_entry.dart';

/// An item's stock movement ledger for a period — opening balance (carried
/// forward from before the period) plus every receive/issue transaction
/// within it — see api_sqlserver/item_ledger.php.
class ItemStockLedger {
  final double openingBalance;
  final DateTime openingDate;
  final List<ItemLedgerEntry> entries;

  const ItemStockLedger({
    required this.openingBalance,
    required this.openingDate,
    required this.entries,
  });
}
