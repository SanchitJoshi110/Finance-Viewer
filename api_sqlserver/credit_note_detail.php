<?php
// GET /credit_note_detail.php?host=...&db=MWP&financial_year_suffix=20232024&scnote_id=184
//
// Line items for one Sales Credit Note. Credit note items live in the
// very same BillDetailInfo<FY> table as ordinary bill items (same
// per-financial-year naming convention as bill_detail.php), just keyed by
// SCNOTEID instead of BillID (see BillDetailInfo's own SCNOTEID column).
// The row shape returned is otherwise identical to bill_detail.php, so
// the app's BillDetailItem model/BillDetailScreen are reused unchanged —
// see BillDetailScreen.scnoteId. Read-only.

require_once __DIR__ . '/config.php';

$financialYearSuffix = $_GET['financial_year_suffix'] ?? '';
$scnoteId = isset($_GET['scnote_id']) ? (int) $_GET['scnote_id'] : 0;

if (!preg_match('/^\d{8}$/', $financialYearSuffix)) {
    send_error(400, 'Invalid financial year suffix: ' . $financialYearSuffix);
}
if ($scnoteId <= 0) {
    send_error(400, 'Invalid or missing scnote_id parameter');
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
     WHERE d.SCNOTEID = ?
     ORDER BY d.SrNo ASC"
);
$stmt->execute([$scnoteId]);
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
