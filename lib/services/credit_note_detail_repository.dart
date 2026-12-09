import '../models/bill_detail_item.dart';

/// Source of one credit note's line items. Lets BillDetailScreen (reused
/// for credit notes — see its `scnoteId` param) be tested with a fake
/// implementation instead of making a real SQL Server connection.
abstract class CreditNoteDetailRepository {
  Future<List<BillDetailItem>> fetchCreditNoteDetail({
    // Appended to the per-financial-year table name (e.g.
    // BillDetailInfo20232024), as selected on the financial year screen.
    required String financialYearSuffix,
    // The selected firm's database (its CompCode from CmpData, chosen on
    // FirmSelectionScreen) — BillDetailInfo/UnitMaster both live in that
    // per-company database.
    required String databaseName,
    required int scnoteId,
  });
}
