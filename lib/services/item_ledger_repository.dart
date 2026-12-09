import '../models/item_stock_ledger.dart';

/// Source of one item's stock movement ledger. Lets ItemStockLedgerScreen
/// be tested with a fake implementation instead of making a real SQL
/// Server connection.
abstract class ItemLedgerRepository {
  Future<ItemStockLedger> fetchItemLedger({
    required int itemId,
    // Appended to the per-financial-year table name (e.g.
    // BillDetailInfo20222023), as selected on the financial year screen.
    required String financialYearSuffix,
    // The selected firm's database (its CompCode from CmpData, chosen on
    // FirmSelectionScreen) — BillDetailInfo lives in that per-company
    // database.
    required String databaseName,
    required DateTime from,
    required DateTime to,
  });
}
