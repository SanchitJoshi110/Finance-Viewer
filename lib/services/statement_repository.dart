import '../models/account_statement.dart';

/// Source of AccountStatement data. Lets StatementScreen be tested with a
/// fake implementation instead of making a real SQL Server connection.
abstract class StatementRepository {
  Future<AccountStatement> fetchStatement({
    int accountId = 1,
    // Appended to the per-financial-year table names (e.g.
    // AccountOpeningBalance20262027, VoucherDetail20262027), as selected
    // on the financial year screen.
    String financialYearSuffix = '20262027',
    // The selected firm's database (its CompCode from CmpData, chosen on
    // FirmSelectionScreen) — AccountMaster/AccountOpeningBalance<FY>/
    // VoucherDetail<FY> all live in that per-company database.
    required String databaseName,
    required DateTime from,
    required DateTime to,
    // Non-null only for an Agent device (see MainMenuScreen) —
    // statement.php rejects the request if accountId isn't within this
    // AgentID's own scope.
    int? agentAccountId,
  });
}
