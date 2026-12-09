import '../models/stock_item.dart';

/// Source of the item catalog. Lets StockScreen be tested with a fake
/// implementation instead of making a real SQL Server connection.
abstract class StockRepository {
  Future<List<StockItem>> fetchStockItems({
    // The selected firm's database (its CompCode from CmpData, chosen on
    // FirmSelectionScreen) — ItemMaster/UnitMaster both live in that
    // per-company database.
    required String databaseName,
    // Paginated (server-side) so the screen can load a fast first page
    // and fetch more on scroll instead of the whole catalog up front.
    required int limit,
    required int offset,
    // Server-side search across description/alt code/id — lets a search
    // reach items beyond whatever page happens to be loaded already.
    String search = '',
  });
}
