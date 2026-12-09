import '../models/invoice.dart';

/// Source of the company-wide bill register. Lets InvoicesScreen be tested
/// with a fake implementation instead of making a real SQL Server
/// connection.
abstract class InvoiceRepository {
  Future<List<Invoice>> fetchInvoices({
    // Appended to the per-financial-year table name (e.g.
    // BillMainInfo20232024), as selected on the financial year screen.
    required String financialYearSuffix,
    // The selected firm's database (its CompCode from CmpData, chosen on
    // FirmSelectionScreen) — BillMainInfo<FY>/AccountMaster/SeriesMaster
    // all live in that per-company database.
    required String databaseName,
    required DateTime from,
    required DateTime to,
    // Non-null only for an Agent device (see MainMenuScreen) — restricts
    // the result to invoices whose account has AgentID = this value.
    int? agentAccountId,
  });
}
