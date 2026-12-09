import 'package:mssql/mssql.dart';
import '../config/sql_server_credentials.dart';
import 'device_activation_store.dart';

/// Read-only wrapper around the SQL Server connection.
///
/// Project rule: this app must never perform anything on this database
/// other than fetching data. Only SELECT statements are allowed here —
/// anything else is rejected before it reaches the connection, and no
/// write/execute method is exposed at all.
///
/// The database to connect to varies per call (the fixed 'Company'
/// database to discover firms, then whichever firm's own database is
/// selected) — only one connection is kept open at a time, reopened
/// against the new database whenever it changes. The host is this
/// installation's own SQL Server IP (assigned at activation time, read
/// from DeviceActivationStore) — a device-wide constant, not something
/// that varies per call the way the database does.
class SqlServerClient {
  SqlServerClient._();
  static final SqlServerClient instance = SqlServerClient._();

  MssqlConnection? _connection;
  String? _connectedDatabase;

  Future<MssqlConnection> _ensureConnected(String databaseName) async {
    final existing = _connection;
    if (existing != null && existing.isOpen && _connectedDatabase == databaseName) {
      return existing;
    }

    final connection = await MssqlConnection.connect(
      host: DeviceActivationStore.instance.sqlServerHostOrThrow,
      port: SqlServerCredentials.port,
      user: SqlServerCredentials.username,
      password: SqlServerCredentials.password,
      database: databaseName,
      // This on-prem server's TLS handshake is rejected by Dart's
      // BoringSSL stack (HandshakeException: UNSUPPORTED_PROTOCOL) —
      // likely an old TLS version. Skip client-driven encryption
      // negotiation for the login instead of forcing a handshake it
      // can't complete.
      encrypt: false,
      trustServerCertificate: true,
      timeout: const Duration(seconds: 15),
    );
    _connection = connection;
    _connectedDatabase = databaseName;
    return connection;
  }

  /// Opens the connection ahead of time (e.g. from a splash screen) so the
  /// first real query doesn't pay the connection-setup cost. Best-effort:
  /// failures are swallowed here and will surface normally on the first
  /// actual query via [select]. Warms up against the fixed 'Company'
  /// database, since that's what FirmSelectionScreen queries first.
  Future<void> warmUp() async {
    try {
      await _ensureConnected('Company');
    } catch (_) {
      // Ignored — the next select() call will surface the real error.
    }
  }

  /// Runs a read-only SELECT query against [databaseName] and returns the
  /// decoded rows.
  Future<List<Map<String, dynamic>>> select(
    String databaseName,
    String sql, [
    Map<String, Object?>? params,
  ]) async {
    if (!sql.trimLeft().toUpperCase().startsWith('SELECT')) {
      throw ArgumentError('Only SELECT queries are permitted on this connection.');
    }

    final connection = await _ensureConnected(databaseName);
    final result = await connection.query(sql, params ?? const {});

    return [
      for (final row in result.rows)
        {for (final name in row.columnNames) name: row[name]},
    ];
  }
}
