import '../models/trial_balance.dart';

/// Source of the company-wide trial balance. Lets TrialBalanceScreen be
/// tested with a fake implementation instead of making a real SQL Server
/// connection.
abstract class TrialBalanceRepository {
  Future<TrialBalance> fetchTrialBalance({
    // Appended to the per-financial-year table names (e.g.
    // VoucherDetail20262027, AccountOpeningBalance20262027), as selected
    // on the financial year screen.
    required String financialYearSuffix,
    // The selected firm's database (its CompCode from CmpData, chosen on
    // FirmSelectionScreen) — AccountMaster/VoucherDetail<FY>/
    // AccountOpeningBalance<FY> all live in that per-company database.
    required String databaseName,
    required DateTime from,
    required DateTime to,
    // Non-null only for an Agent device (see MainMenuScreen) — restricts
    // the result to accounts with AgentID = this value.
    int? agentAccountId,
  });
}
