/// SQL Server connection details for THIS PROJECT ONLY.
///
/// Kept local to this file, not stored anywhere outside the project
/// (no persistent assistant memory, no other repo). Do not commit this
/// file to a shared/public repository or share it outside the project.
///
/// This connection must only ever be used to fetch (SELECT) data — see
/// SqlServerClient, which rejects any non-SELECT statement.
///
/// No fixed `host` or `database` here: port/user/password are shared
/// across every customer, but the database varies per request (the
/// fixed 'Company' database to discover firms, then each firm's own
/// database — see SqlServerClient.select's databaseName parameter), and
/// the host is now this specific installation's own SQL Server IP,
/// assigned at activation time and read from DeviceActivationStore (see
/// SqlServerClient) — not a value every install shares.
class SqlServerCredentials {
  SqlServerCredentials._();

  static const int port = 1433;
  static const String username = 'sa';
  static const String password = 'YOUR_SQL_PASSWORD';
}

//20262027
//AccountId : 1877, 1249, 1081, 2314

//2314 : Debit : 28407

// 0 : Debit, 1 : Credit
