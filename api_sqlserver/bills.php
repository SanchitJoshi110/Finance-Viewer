<?php
// GET /bills.php?host=...&db=WSML&financial_year_suffix=20232024&from=2023-04-01&to=2024-03-31
//
// Company-wide bill register (not filtered by account) — every bill raised
// by this firm in the selected financial year/date range, across all
// parties. Table name follows the same per-financial-year convention as
// statement.php (e.g. BillMainInfo20232024). Read-only.

require_once __DIR__ . '/config.php';

$financialYearSuffix = $_GET['financial_year_suffix'] ?? '';
$from = $_GET['from'] ?? '';
$to = $_GET['to'] ?? '';

if (!preg_match('/^\d{8}$/', $financialYearSuffix)) {
    send_error(400, 'Invalid financial year suffix: ' . $financialYearSuffix);
}
if (!preg_match('/^\d{4}-\d{2}-\d{2}$/', $from) || !preg_match('/^\d{4}-\d{2}-\d{2}$/', $to)) {
    send_error(400, 'from/to must be YYYY-MM-DD');
}

$billMainTable = 'BillMainInfo' . $financialYearSuffix;

$host = get_requested_host();
$databaseName = get_requested_database_name();
$agentId = get_requested_agent_id();
$conn = get_db_connection($host, $databaseName);

if ($agentId !== null) {
    // Inner join here (not left) is deliberate: an Agent device must
    // only ever see bills for accounts assigned to them, so a bill whose
    // AccountMaster row is missing entirely (and so has no AgentID to
    // check) is excluded rather than shown.
    $stmt = $conn->prepare(
        "SELECT b.BillID, b.PDOCNO AS BillNo, CONVERT(char(10), b.BillDate, 120) AS BillDate,
                b.AccountName, b.AccountID, b.CC, b.NAmt,
                s.Series AS SeriesName,
                a.Station AS Station, a.Address AS Address
         FROM $billMainTable b
         LEFT JOIN SeriesMaster s ON b.SeriesID = s.SeriesID
         INNER JOIN AccountMaster a ON b.AccountID = a.AccountID
         WHERE b.BillDate BETWEEN ? AND ? AND a.AgentID = ?
         ORDER BY b.BillDate DESC, b.BillID DESC"
    );
    $stmt->execute([$from, $to, $agentId]);
} else {
    $stmt = $conn->prepare(
        "SELECT b.BillID, b.PDOCNO AS BillNo, CONVERT(char(10), b.BillDate, 120) AS BillDate,
                b.AccountName, b.AccountID, b.CC, b.NAmt,
                s.Series AS SeriesName,
                a.Station AS Station, a.Address AS Address
         FROM $billMainTable b
         LEFT JOIN SeriesMaster s ON b.SeriesID = s.SeriesID
         LEFT JOIN AccountMaster a ON b.AccountID = a.AccountID
         WHERE b.BillDate BETWEEN ? AND ?
         ORDER BY b.BillDate DESC, b.BillID DESC"
    );
    $stmt->execute([$from, $to]);
}
$rows = $stmt->fetchAll(PDO::FETCH_ASSOC);
$conn = null;

$bills = [];
foreach ($rows as $row) {
    $bills[] = [
        'billId' => (int) $row['BillID'],
        'billNo' => $row['BillNo'] ?? '',
        'date' => $row['BillDate'],
        'partyName' => trim($row['AccountName'] ?? ''),
        'accountId' => $row['AccountID'] !== null ? (int) $row['AccountID'] : null,
        'terms' => trim($row['CC'] ?? ''),
        'series' => trim($row['SeriesName'] ?? ''),
        'station' => trim($row['Station'] ?? ''),
        'address' => trim($row['Address'] ?? ''),
        'amount' => round((float) $row['NAmt'], 2),
    ];
}

echo json_encode(['bills' => $bills]);
