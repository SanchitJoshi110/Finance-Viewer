<?php
// GET /credit_notes.php?host=...&db=MWP&financial_year_suffix=20232024&from=2023-04-01&to=2024-03-31
//
// Company-wide credit note register (not filtered by account) — every
// Sales Credit Note raised by this firm in the selected financial
// year/date range, across all parties. Table name follows the same
// per-financial-year convention as bills.php (e.g. SCNMainInfo20232024).
// Read-only. Reuses the same response shape as bills.php (billId/billNo/
// date/partyName/...) so the app's Invoice model/InvoicesScreen can be
// reused unchanged for credit notes — see InvoicesScreen.isCreditNote.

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

$scnMainTable = 'SCNMainInfo' . $financialYearSuffix;

$host = get_requested_host();
$databaseName = get_requested_database_name();
$agentId = get_requested_agent_id();
$conn = get_db_connection($host, $databaseName);

if ($agentId !== null) {
    // Inner join here (not left) is deliberate: an Agent device must
    // only ever see credit notes for accounts assigned to them, so a
    // note whose AccountMaster row is missing entirely (and so has no
    // AgentID to check) is excluded rather than shown — matches
    // bills.php's own agent filtering.
    $stmt = $conn->prepare(
        "SELECT s.SCNOTEID, s.BillNo, CONVERT(char(10), s.BillDate, 120) AS BillDate,
                s.AccountName, s.AccountID, s.CC, s.NAmt,
                a.Station AS Station, a.Address AS Address
         FROM $scnMainTable s
         INNER JOIN AccountMaster a ON s.AccountID = a.AccountID
         WHERE s.BillDate BETWEEN ? AND ? AND a.AgentID = ?
         ORDER BY s.BillDate DESC, s.SCNOTEID DESC"
    );
    $stmt->execute([$from, $to, $agentId]);
} else {
    $stmt = $conn->prepare(
        "SELECT s.SCNOTEID, s.BillNo, CONVERT(char(10), s.BillDate, 120) AS BillDate,
                s.AccountName, s.AccountID, s.CC, s.NAmt,
                a.Station AS Station, a.Address AS Address
         FROM $scnMainTable s
         LEFT JOIN AccountMaster a ON s.AccountID = a.AccountID
         WHERE s.BillDate BETWEEN ? AND ?
         ORDER BY s.BillDate DESC, s.SCNOTEID DESC"
    );
    $stmt->execute([$from, $to]);
}
$rows = $stmt->fetchAll(PDO::FETCH_ASSOC);
$conn = null;

$creditNotes = [];
foreach ($rows as $row) {
    $creditNotes[] = [
        'billId' => (int) $row['SCNOTEID'],
        'billNo' => $row['BillNo'] !== null ? (string) $row['BillNo'] : '',
        'date' => $row['BillDate'],
        'partyName' => trim($row['AccountName'] ?? ''),
        'accountId' => $row['AccountID'] !== null ? (int) $row['AccountID'] : null,
        'terms' => trim($row['CC'] ?? ''),
        // Every row here is a Sales Credit Note, so unlike bills.php there
        // is no per-row SeriesMaster lookup — this list is always "SCN".
        'series' => 'SCN',
        'station' => trim($row['Station'] ?? ''),
        'address' => trim($row['Address'] ?? ''),
        'amount' => round((float) $row['NAmt'], 2),
    ];
}

echo json_encode(['bills' => $creditNotes]);
