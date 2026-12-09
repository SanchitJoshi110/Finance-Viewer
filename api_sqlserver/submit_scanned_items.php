<?php
// POST /submit_scanned_items.php?host=...&db=WSML
// Body (JSON): {"financial_year_suffix": "20262027", "account_id": 1877,
//               "items": [{"itemId": 5, "itemName": "...", "quantity": 3,
//                          "unitId": 2}, ...]}
//
// Scan Stock "Submit": writes one PLMaster<FY> header row, then that
// many PLDetail<FY> line rows (see Table Structures/PLMASTER.sql,
// PLDETAIL.sql). Both tables' PLID/PLNo columns are plain NOT NULL ints
// with no IDENTITY/default, so each is generated as MAX(column)+1 in
// its own table (PLMaster<FY> starts empty, so the very first
// submission gets PLID = PLNo = 1). PLDetail's SrNo numbers the scanned
// lines 1, 2, 3... within this one PLID only — always restarting at 1,
// since every submission writes a brand new PLID.
// Everything is written inside one transaction: either the header and
// every line are saved, or none of it is.

require_once __DIR__ . '/config.php';
header('Access-Control-Allow-Methods: GET, POST, OPTIONS');

if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
    send_error(405, 'Method not allowed');
}

$requestBody = json_decode(file_get_contents('php://input'), true);
if (!is_array($requestBody)) {
    send_error(400, 'Invalid JSON body');
}

$financialYearSuffix = $requestBody['financial_year_suffix'] ?? '';
$accountId = isset($requestBody['account_id']) ? (int) $requestBody['account_id'] : 0;
$items = $requestBody['items'] ?? [];

if (!preg_match('/^\d{8}$/', $financialYearSuffix)) {
    send_error(400, 'Invalid financial year suffix: ' . $financialYearSuffix);
}
if ($accountId <= 0) {
    send_error(400, 'Invalid or missing account_id parameter');
}
if (!is_array($items) || count($items) === 0) {
    send_error(400, 'No items to submit');
}

$plMasterTable = 'PLMaster' . $financialYearSuffix;
$plDetailTable = 'PLDetail' . $financialYearSuffix;

$host = get_requested_host();
$databaseName = get_requested_database_name();
$conn = get_db_connection($host, $databaseName);

try {
    $conn->beginTransaction();

    $nextPlIdRow = $conn->query("SELECT ISNULL(MAX(PLID), 0) + 1 AS NextPLID FROM $plMasterTable")
        ->fetch(PDO::FETCH_ASSOC);
    $plId = (int) $nextPlIdRow['NextPLID'];

    $nextPlNoRow = $conn->query("SELECT ISNULL(MAX(PLNo), 0) + 1 AS NextPLNo FROM $plMasterTable")
        ->fetch(PDO::FETCH_ASSOC);
    $plNo = (int) $nextPlNoRow['NextPLNo'];

    $conn->prepare("INSERT INTO $plMasterTable (PLID, PLNo, AccountID, pDate) VALUES (?, ?, ?, GETDATE())")
        ->execute([$plId, $plNo, $accountId]);

    $insertDetailStmt = $conn->prepare(
        "INSERT INTO $plDetailTable (PLID, ItemID, Qnty, Item1, SrNo, UnitID) VALUES (?, ?, ?, ?, ?, ?)"
    );

    $insertedCount = 0;
    $srNo = 1;
    foreach ($items as $item) {
        $itemId = isset($item['itemId']) ? (int) $item['itemId'] : 0;
        $itemName = trim($item['itemName'] ?? '');
        $quantity = isset($item['quantity']) ? (float) $item['quantity'] : 0;
        $unitId = isset($item['unitId']) && $item['unitId'] !== null ? (int) $item['unitId'] : null;

        if ($itemId <= 0 || $quantity <= 0) {
            throw new RuntimeException('Invalid item in submission');
        }

        $insertDetailStmt->execute([$plId, $itemId, $quantity, $itemName, $srNo, $unitId]);
        $srNo++;
        $insertedCount++;
    }

    $conn->commit();
} catch (Throwable $e) {
    if ($conn->inTransaction()) {
        $conn->rollBack();
    }
    $conn = null;
    send_error(500, 'Failed to submit items: ' . $e->getMessage());
}

$conn = null;

echo json_encode(['plId' => $plId, 'plNo' => $plNo, 'insertedCount' => $insertedCount]);
