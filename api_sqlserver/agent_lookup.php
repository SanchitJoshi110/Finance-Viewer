<?php
// GET /agent_lookup.php?host=...&db=...&phone=...
//
// For an "Agent" device (see api_mysql's Agent field / admin_tool's
// "Agent Wise" toggle): resolves this device's registered phone number
// to its own AccountID in the selected firm's AccountMaster, by matching
// against MobileNo1. That AccountID then becomes the AgentID filter
// applied everywhere else this firm's AccountMaster-backed data is
// fetched (accounts.php, bills.php, statement.php, trial_balance.php) —
// see MainMenuScreen, which calls this once per company selection.
//
// Phone numbers are compared on their last 10 digits after stripping
// everything but digits, so formatting differences (spaces, dashes, a
// leading +91/0) between how a number was typed at registration and how
// it's stored in MobileNo1 don't cause a false "not found".

require_once __DIR__ . '/config.php';

$host = get_requested_host();
$databaseName = get_requested_database_name();

$phone = $_GET['phone'] ?? '';
$phoneDigits = preg_replace('/\D+/', '', $phone);
if ($phoneDigits === '' || strlen($phoneDigits) < 10) {
    send_error(400, 'Invalid or missing phone parameter');
}
$last10 = substr($phoneDigits, -10);

$conn = get_db_connection($host, $databaseName);

$stmt = $conn->prepare(
    "SELECT TOP 1 AccountID
     FROM AccountMaster
     WHERE MobileNo1 IS NOT NULL
       AND RIGHT(REPLACE(REPLACE(REPLACE(REPLACE(MobileNo1, ' ', ''), '-', ''), '+', ''), '.', ''), 10) = ?"
);
$stmt->execute([$last10]);
$row = $stmt->fetch(PDO::FETCH_ASSOC);
$conn = null;

echo json_encode([
    'accountId' => $row ? (int) $row['AccountID'] : null,
]);
