<?php
// DB connection for the PHP test API, separate from the app's production
// direct-socket connection (lib/config/sql_server_credentials.dart, which
// stays untouched) — same production credentials, reached over HTTP
// instead of a raw TDS socket.
//
// Neither the host nor the database is fixed anymore. The database
// varies per firm (Company database's CmpData table lists each firm's
// own database by CompCode; companies.php always connects to the fixed
// 'Company' database name, but even that lives on a per-customer server).
// The host is now this specific installation's own SQL Server IP,
// assigned at activation time (see api_mysql/) and sent by the app as
// the `host` query parameter on every request. Both `host` and `db` are
// validated strictly here before use since they're interpolated into the
// connection string.

header('Access-Control-Allow-Origin: *');
header('Access-Control-Allow-Methods: GET, OPTIONS');
header('Access-Control-Allow-Headers: Content-Type');
header('Content-Type: application/json; charset=utf-8');

if ($_SERVER['REQUEST_METHOD'] === 'OPTIONS') {
    http_response_code(204);
    exit;
}

const DB_PORT = 1433;
const DB_USER = 'sa';
const DB_PASS = 'multirevo110';

function get_db_connection(string $host, string $databaseName): PDO
{
    try {
        return new PDO(
            // LoginTimeout=5: this server's PHP max_execution_time is only
            // 10s — the driver's own default connect timeout (30s+) means
            // an unreachable host gets killed by PHP mid-connection before
            // our own catch block below ever runs, so the response comes
            // back completely empty instead of a real error. Failing
            // fast and predictably at 5s leaves headroom for the catch
            // block to actually respond within the 10s budget.
            'sqlsrv:Server=' . $host . ',' . DB_PORT . ';Database=' . $databaseName . ';LoginTimeout=5',
            DB_USER,
            DB_PASS,
            [PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION]
        );
    } catch (PDOException $e) {
        http_response_code(500);
        // Native SQL Server/ODBC driver error messages (esp. on Windows)
        // often contain non-UTF-8 bytes, which makes json_encode() return
        // false — echoing false prints nothing at all, hiding the real
        // error behind an empty 500 response. JSON_INVALID_UTF8_SUBSTITUTE
        // replaces bad bytes instead of failing outright.
        echo json_encode(
            ['error' => 'Database connection failed: ' . $e->getMessage()],
            JSON_INVALID_UTF8_SUBSTITUTE
        );
        exit;
    }
}

function send_error(int $statusCode, string $message): void
{
    http_response_code($statusCode);
    echo json_encode(['error' => $message], JSON_INVALID_UTF8_SUBSTITUTE);
    exit;
}

// Reads and strictly validates the `db` query parameter (a firm's
// CompCode) before it's ever interpolated into a connection string.
function get_requested_database_name(): string
{
    $db = $_GET['db'] ?? '';
    if (!preg_match('/^[A-Za-z0-9_]+$/', $db)) {
        send_error(400, 'Invalid or missing db parameter');
    }
    return $db;
}

// Reads and strictly validates the `host` query parameter (this
// installation's assigned SQL Server IP) before it's ever interpolated
// into a connection string. IPv4 only — matches how these are assigned
// via the MySQL login table's IP column today.
function get_requested_host(): string
{
    $host = $_GET['host'] ?? '';
    if (!filter_var($host, FILTER_VALIDATE_IP, FILTER_FLAG_IPV4)) {
        send_error(400, 'Invalid or missing host parameter');
    }
    return $host;
}

// Reads the optional `agentId` query parameter — only sent by an
// "Agent" device (see agent_lookup.php), the AccountID this device
// resolved from its own registered phone number. When present, every
// AccountMaster-backed endpoint (accounts.php, bills.php, statement.php,
// trial_balance.php) restricts its results to AgentID = this value, so
// an agent only ever sees the accounts assigned to them. Absent entirely
// for a normal (non-agent) device — behavior stays exactly as before.
function get_requested_agent_id(): ?int
{
    if (!isset($_GET['agentId']) || $_GET['agentId'] === '') {
        return null;
    }
    $agentId = $_GET['agentId'];
    if (!preg_match('/^\d+$/', $agentId)) {
        send_error(400, 'Invalid agentId parameter');
    }
    return (int) $agentId;
}
