<?php
// GET /item_by_barcode.php?host=...&db=WSML&barcode=...
//
// Scan Stock: resolves a scanned QR/barcode's raw text against
// ItemMaster.ItemAltCode (not BarCode — the scanned code is the item's
// alt code) and returns that row's ItemID, Item1 (item name), and
// UnitID (carried through to PLDetail<FY> on Submit). Read-only.
// Returns {"item": null} (HTTP 200) when no row matches — the app
// treats that the same as an unrecognized code.

require_once __DIR__ . '/config.php';

$barcode = trim($_GET['barcode'] ?? '');
if ($barcode === '') {
    send_error(400, 'Invalid or missing barcode parameter');
}

$host = get_requested_host();
$databaseName = get_requested_database_name();
$conn = get_db_connection($host, $databaseName);

$stmt = $conn->prepare('SELECT ItemID, Item1, UnitID FROM ItemMaster WHERE ItemAltCode = ?');
$stmt->execute([$barcode]);
$row = $stmt->fetch(PDO::FETCH_ASSOC);
$conn = null;

if ($row === false) {
    echo json_encode(['item' => null]);
    exit;
}

echo json_encode([
    'item' => [
        'itemId' => $row['ItemID'] !== null ? (int) $row['ItemID'] : 0,
        'itemName' => trim($row['Item1'] ?? ''),
        'unitId' => $row['UnitID'] !== null ? (int) $row['UnitID'] : null,
    ],
]);
