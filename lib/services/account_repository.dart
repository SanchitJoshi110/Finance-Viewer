import '../models/account_summary.dart';

/// Source of the account list for AccountSelectionScreen. Lets it be
/// tested with a fake implementation instead of a real SQL Server
/// connection.
abstract class AccountRepository {
  /// [databaseName] is the selected firm's database (its CompCode from
  /// CmpData, chosen on FirmSelectionScreen) — AccountMaster lives in
  /// that per-company database, not a shared one.
  ///
  /// [agentAccountId] is non-null only for an Agent device (see
  /// MainMenuScreen) — restricts the result to AgentID = this value.
  Future<List<AccountSummary>> fetchAccounts(String databaseName, {int? agentAccountId});
}
