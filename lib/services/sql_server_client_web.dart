/// Web stub for SqlServerClient — the `mssql` package (a native Android/iOS
/// TDS socket client) can't compile for web at all (one of its constants
/// is a 64-bit integer literal outside JavaScript's safe range), and it
/// was never the real data path on any platform anyway: every screen
/// already fetches through the HTTP PHP API (Http*Repository classes),
/// this direct-socket client only ever ran as a best-effort background
/// warm-up (see SplashScreen) whose failures are already silently
/// swallowed. So on web, warm-up is just a no-op, and [select] — never
/// actually called there — throws immediately with a clear message rather
/// than pretending to connect somewhere.
class SqlServerClient {
  SqlServerClient._();
  static final SqlServerClient instance = SqlServerClient._();

  Future<void> warmUp() async {}

  Future<List<Map<String, dynamic>>> select(
    String databaseName,
    String sql, [
    Map<String, Object?>? params,
  ]) {
    throw UnsupportedError('Direct SQL Server connections are not supported on web — use the HTTP API instead.');
  }
}
