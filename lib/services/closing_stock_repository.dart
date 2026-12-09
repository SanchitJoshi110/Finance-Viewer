import '../models/closing_stock_item.dart';

/// Source of the closing stock list. Lets ClosingStockScreen be tested
/// with a fake implementation instead of making a real SQL Server
/// connection.
abstract class ClosingStockRepository {
  Future<List<ClosingStockItem>> fetchClosingStock({
    // The selected firm's database (its CompCode from CmpData, chosen on
    // FirmSelectionScreen) — ItemMaster/UnitMaster/ItemOpeningBalance/
    // BillDetailInfo all live in that per-company database.
    required String databaseName,
    // Appended to the per-financial-year table names (e.g.
    // ItemOpeningBalance20232024, BillDetailInfo20232024), as selected on
    // the financial year screen.
    required String financialYearSuffix,
    // Paginated (server-side) so the screen can load a fast first page
    // and fetch more on scroll instead of the whole catalog up front.
    required int limit,
    required int offset,
    // Server-side search across description/alt code/id — lets a search
    // reach items beyond whatever page happens to be loaded already.
    String search = '',
  });
}
