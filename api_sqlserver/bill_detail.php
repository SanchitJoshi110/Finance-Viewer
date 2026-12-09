<?php
// GET /bill_detail.php?host=...&db=WSML&financial_year_suffix=20232024&bill_id=4062
//
// Line items for one bill — BillDetailInfo<FY> (same per-financial-year
// table naming convention as bills.php/statement.php), filtered by BillID
// (from bills.php's `billId`), joined with UnitMaster for the unit's
// display text (BillDetailInfo only stores UnitID). Read-only.

require_once __DIR__ . '/config.php';

$financialYearSuffix = $_GET['financial_year_suffix'] ?? '';
$billId = isset($_GET['bill_id']) ? (int) $_GET['bill_id'] : 0;

if (!preg_match('/^\d{8}$/', $financialYearSuffix)) {
    send_error(400, 'Invalid financial year suffix: ' . $financialYearSuffix);
}
if ($billId <= 0) {
    send_error(400, 'Invalid or missing bill_id parameter');
}

$billDetailTable = 'BillDetailInfo' . $financialYearSuffix;

$host = get_requested_host();
$databaseName = get_requested_database_name();
$conn = get_db_connection($host, $databaseName);

$stmt = $conn->prepare(
    "SELECT d.SrNo, d.Description, d.HsnCode, d.Qnty, u.Unit AS UnitText,
            d.BRate, d.DP1, d.rate, d.Tax, d.DP2, d.Amt
     FROM $billDetailTable d
     LEFT JOIN UnitMaster u ON d.UnitID = u.UnitID
     WHERE d.BillID = ?
     ORDER BY d.SrNo ASC"
);
$stmt->execute([$billId]);
$rows = $stmt->fetchAll(PDO::FETCH_ASSOC);
$conn = null;

$items = [];
foreach ($rows as $row) {
    $items[] = [
        'srNo' => $row['SrNo'] !== null ? (int) $row['SrNo'] : 0,
        'description' => trim($row['Description'] ?? ''),
        'hsnCode' => trim($row['HsnCode'] ?? ''),
        'qnty' => (float) $row['Qnty'],
        'unit' => trim($row['UnitText'] ?? ''),
        'basicRate' => round((float) $row['BRate'], 2),
        'discPer1' => round((float) $row['DP1'], 2),
        'rate' => round((float) $row['rate'], 2),
        'gstPer' => round((float) $row['Tax'], 2),
        'discPer2' => round((float) $row['DP2'], 2),
        'amount' => round((float) $row['Amt'], 2),
    ];
}

echo json_encode(['items' => $items]);
