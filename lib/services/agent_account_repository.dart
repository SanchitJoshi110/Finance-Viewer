/// Resolves an Agent device's own AccountID within a specific firm's
/// AccountMaster, by matching its registered phone number against
/// MobileNo1 (see agent_lookup.php). Called once per company selection
/// by MainMenuScreen — the result becomes the AgentID filter applied to
/// every AccountMaster-backed fetch for that firm (accounts, invoices,
/// statements, trial balance).
abstract class AgentAccountRepository {
  /// Returns null if this phone number isn't linked to any account in
  /// this firm's AccountMaster — MainMenuScreen shows a blocking error
  /// in that case rather than proceeding.
  Future<int?> resolveAccountId({
    required String databaseName,
    required String phone,
  });
}
