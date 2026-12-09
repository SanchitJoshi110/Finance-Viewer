<?php
// GET /item_ledger.php?host=...&db=WSML&financial_year_suffix=20222023&item_id=1024&from=2022-04-01&to=2023-03-31
//
// Stock movement ledger for one item — BillDetailInfo<FY> filtered by
// ItemID. FIR ('R' = Received, 'I' = Issued) gives each row's signed
// quantity; balance is the running Receive-minus-Issue total, carried
// forward from every transaction dated before `from`. Read-only.

require_once __DIR__ . '/config.php';

$financialYearSuffix = $_GET['financial_year_suffix'] ?? '';
$itemId = isset($_GET['item_id']) ? (int) $_GET['item_id'] : 0;
$from = $_GET['from'] ?? '';
$to = $_GET['to'] ?? '';

if (!preg_match('/^\d{8}$/', $financialYearSuffix)) {
    send_error(400, 'Invalid financial year suffix: ' . $financialYearSuffix);
}
if ($itemId <= 0) {
    send_error(400, 'Invalid or missing item_id parameter');
}
if (!preg_match('/^\d{4}-\d{2}-\d{2}$/', $from) || !preg_match('/^\d{4}-\d{2}-\d{2}$/', $to)) {
    send_error(400, 'from/to must be YYYY-MM-DD');
}

$billDetailTable = 'BillDetailInfo' . $financialYearSuffix;

$host = get_requested_host();
$databaseName = get_requested_database_name();
$conn = get_db_connection($host, $databaseName);

// Carry forward every transaction dated before the selected period, so
// changing the date range shows the running balance as of that date
// rather than always starting at zero.
$stmt = $conn->prepare(
    "SELECT
        SUM(CASE WHEN FIR = 'R' THEN Qnty ELSE 0 END) AS PriorReceive,
        SUM(CASE WHEN FIR = 'I' THEN Qnty ELSE 0 END) AS PriorIssue
     FROM $billDetailTable
     WHERE ItemID = ? AND tDate < ?"
);
$stmt->execute([$itemId, $from]);
$prior = $stmt->fetch(PDO::FETCH_ASSOC);
$openingBalance = ($prior && $prior['PriorReceive'] !== null ? (float) $prior['PriorReceive'] : 0.0)
    - ($prior && $prior['PriorIssue'] !== null ? (float) $prior['PriorIssue'] : 0.0);

$stmt = $conn->prepare(
    "SELECT CONVERT(char(10), tDate, 120) AS tDate, Narration, FIR, Qnty
     FROM $billDetailTable
     WHERE ItemID = ? AND tDate BETWEEN ? AND ?
     ORDER BY tDate ASC, FIR ASC, TransType ASC"
);
$stmt->execute([$itemId, $from, $to]);
$rows = $stmt->fetchAll(PDO::FETCH_ASSOC);
$conn = null;

$runningBalance = $openingBalance;
$entries = [];
foreach ($rows as $row) {
    $qnty = (float) $row['Qnty'];
    $isReceive = trim($row['FIR'] ?? '') === 'R';
    $runningBalance += $isReceive ? $qnty : -$qnty;

    $entries[] = [
        'date' => $row['tDate'],
        'narration' => trim($row['Narration'] ?? ''),
        'quantity' => $isReceive ? $qnty : -$qnty,
        'balance' => $runningBalance,
    ];
}

echo json_encode([
    'openingBalance' => $openingBalance,
    'openingDate' => $from,
    'entries' => $entries,
]);
