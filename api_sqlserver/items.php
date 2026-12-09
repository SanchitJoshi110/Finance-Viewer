<?php
// GET /items.php?host=...&db=WSML&limit=15&offset=0&search=optional
//
// Item catalog (ItemMaster) for the Stock screen — a plain browsable
// reference list, not tied to a financial year. Joined with UnitMaster for
// the unit's display text (ItemMaster only stores UnitID). Paginated
// (limit/offset) so the app can load a first page fast and fetch more on
// scroll; `search` matches description/alt code/id server-side instead of
// only filtering whatever page is already loaded. Read-only.

require_once __DIR__ . '/config.php';

$limit = isset($_GET['limit']) ? (int) $_GET['limit'] : 15;
$offset = isset($_GET['offset']) ? (int) $_GET['offset'] : 0;
$search = trim($_GET['search'] ?? '');

if ($limit <= 0 || $limit > 200) {
    send_error(400, 'Invalid limit parameter');
}
if ($offset < 0) {
    send_error(400, 'Invalid offset parameter');
}

$host = get_requested_host();
$databaseName = get_requested_database_name();
$conn = get_db_connection($host, $databaseName);

$whereClause = '';
$params = [];
if ($search !== '') {
    $whereClause = 'WHERE m.Item1 LIKE ? OR m.ItemAltCode LIKE ? OR CAST(m.ItemID AS VARCHAR(20)) LIKE ?';
    $likeSearch = '%' . $search . '%';
    $params = [$likeSearch, $likeSearch, $likeSearch];
}

// $offset/$limit are interpolated directly (not bound) — both are
// forced to int above, so this is safe, and some SQL Server ODBC/PDO
// driver versions fail to bind OFFSET/FETCH NEXT values as parameters
// (they arrive string-typed, which the driver can choke on), turning
// into an uncaught PDOException and a blank HTTP 500.
$stmt = $conn->prepare(
    "SELECT m.ItemID, m.ItemAltCode, m.Item1, m.ItemSize, u.Unit AS UnitText
     FROM ItemMaster m
     LEFT JOIN UnitMaster u ON m.UnitID = u.UnitID
     $whereClause
     ORDER BY m.Item1 ASC
     OFFSET $offset ROWS FETCH NEXT $limit ROWS ONLY"
);
$stmt->execute($params);
$rows = $stmt->fetchAll(PDO::FETCH_ASSOC);
$conn = null;

$items = [];
foreach ($rows as $row) {
    $items[] = [
        'itemId' => $row['ItemID'] !== null ? (int) $row['ItemID'] : 0,
        'altCode' => trim($row['ItemAltCode'] ?? ''),
        'description' => trim($row['Item1'] ?? ''),
        'size' => trim($row['ItemSize'] ?? ''),
        'unit' => trim($row['UnitText'] ?? ''),
    ];
}

echo json_encode(['items' => $items]);
