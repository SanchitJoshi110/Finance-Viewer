<?php
// GET /closing_stock.php?host=...&db=WSML&financial_year_suffix=20232024&limit=15&offset=0&search=optional
//
// Item catalog (ItemMaster) paginated/searched exactly like items.php, but
// each row also carries its closing stock balance for the selected
// financial year: ItemOpeningBalance<FY>.OpeningBalance + the net
// Receive-minus-Issue movement summed across the whole of
// BillDetailInfo<FY> for that item (the table only holds that year's
// transactions, so summing all of it gives the balance as of the end of
// that year — the same number the last row of item_ledger.php's ledger
// for that item would show). Read-only.

require_once __DIR__ . '/config.php';

$financialYearSuffix = $_GET['financial_year_suffix'] ?? '';
$limit = isset($_GET['limit']) ? (int) $_GET['limit'] : 15;
$offset = isset($_GET['offset']) ? (int) $_GET['offset'] : 0;
$search = trim($_GET['search'] ?? '');

if (!preg_match('/^\d{8}$/', $financialYearSuffix)) {
    send_error(400, 'Invalid financial year suffix: ' . $financialYearSuffix);
}
if ($limit <= 0 || $limit > 200) {
    send_error(400, 'Invalid limit parameter');
}
if ($offset < 0) {
    send_error(400, 'Invalid offset parameter');
}

$itemOpeningTable = 'ItemOpeningBalance' . $financialYearSuffix;
$billDetailTable = 'BillDetailInfo' . $financialYearSuffix;

$host = get_requested_host();
$databaseName = get_requested_database_name();
$conn = get_db_connection($host, $databaseName);

$whereClause = '';
$searchParams = [];
if ($search !== '') {
    $whereClause = 'WHERE m.Item1 LIKE ? OR m.ItemAltCode LIKE ? OR CAST(m.ItemID AS VARCHAR(20)) LIKE ?';
    $likeSearch = '%' . $search . '%';
    $searchParams = [$likeSearch, $likeSearch, $likeSearch];
}

// $offset/$limit are interpolated directly (not bound) — both are forced
// to int above, and some SQL Server ODBC/PDO driver versions fail to bind
// OFFSET/FETCH NEXT values as parameters (see items.php for the same
// note), turning into an uncaught PDOException and a blank HTTP 500.
// Plain `ORDER BY Item1` sorts by raw collation, which puts blank/
// punctuation-only descriptions (quotes, asterisks, dots — junk/legacy
// rows) ahead of real item names, so the list doesn't read as
// alphabetical to a human. Items that actually start with a letter sort
// first (alphabetically among themselves); everything else follows.
$stmt = $conn->prepare(
    "SELECT m.ItemID, m.ItemAltCode, m.Item1, m.ItemSize, m.HSNCode, u.Unit AS UnitText
     FROM ItemMaster m
     LEFT JOIN UnitMaster u ON m.UnitID = u.UnitID
     $whereClause
     ORDER BY CASE WHEN m.Item1 LIKE '[A-Za-z]%' THEN 0 ELSE 1 END, m.Item1 ASC
     OFFSET $offset ROWS FETCH NEXT $limit ROWS ONLY"
);
$stmt->execute($searchParams);
$itemRows = $stmt->fetchAll(PDO::FETCH_ASSOC);
$conn2 = $conn;

$itemIds = array_map(function ($row) {
    return (int) $row['ItemID'];
}, $itemRows);

$balances = [];
if (!empty($itemIds)) {
    $placeholders = implode(',', array_fill(0, count($itemIds), '?'));

    $stmt = $conn2->prepare(
        "SELECT ItemID, OpeningBalance FROM $itemOpeningTable WHERE ItemID IN ($placeholders)"
    );
    $stmt->execute($itemIds);
    foreach ($stmt->fetchAll(PDO::FETCH_ASSOC) as $row) {
        $balances[(int) $row['ItemID']] = (float) $row['OpeningBalance'];
    }

    $stmt = $conn2->prepare(
        "SELECT ItemID,
                SUM(CASE WHEN FIR = 'R' THEN Qnty ELSE 0 END) AS TotalReceive,
                SUM(CASE WHEN FIR = 'I' THEN Qnty ELSE 0 END) AS TotalIssue
         FROM $billDetailTable
         WHERE ItemID IN ($placeholders)
         GROUP BY ItemID"
    );
    $stmt->execute($itemIds);
    foreach ($stmt->fetchAll(PDO::FETCH_ASSOC) as $row) {
        $itemId = (int) $row['ItemID'];
        $movement = (float) $row['TotalReceive'] - (float) $row['TotalIssue'];
        $balances[$itemId] = ($balances[$itemId] ?? 0.0) + $movement;
    }
}
$conn = null;

$items = [];
foreach ($itemRows as $row) {
    $itemId = (int) $row['ItemID'];
    $items[] = [
        'itemId' => $itemId,
        'altCode' => trim($row['ItemAltCode'] ?? ''),
        'description' => trim($row['Item1'] ?? ''),
        'size' => trim($row['ItemSize'] ?? ''),
        'unit' => trim($row['UnitText'] ?? ''),
        'hsnCode' => trim($row['HSNCode'] ?? ''),
        'balance' => $balances[$itemId] ?? 0.0,
    ];
}

echo json_encode(['items' => $items]);
