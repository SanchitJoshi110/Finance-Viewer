<?php
// GET /companies.php?host=...
//
// Returns every firm from the fixed 'Company' database's CmpData table
// that's been opted into the mobile/web app (MobileApp = 1), alphabetically
// by name. Unlike the other endpoints, the database name is always the
// fixed 'Company' — it's how a firm's own database name (CompCode) gets
// discovered in the first place, so it can never depend on a `db` request
// parameter. The server it lives on still varies per installation, so
// `host` is still required.

require_once __DIR__ . '/config.php';

$host = get_requested_host();
$conn = get_db_connection($host, 'Company');

$stmt = $conn->query(
    "SELECT CompID, CompCode, CompName, GstNo, PanNo, Station
     FROM CmpData
     WHERE CompCode IS NOT NULL AND LTRIM(RTRIM(CompCode)) <> ''
       AND CompName IS NOT NULL AND LTRIM(RTRIM(CompName)) <> ''
       AND MobileApp = 1
     ORDER BY CompName ASC"
);
$rows = $stmt->fetchAll(PDO::FETCH_ASSOC);
$conn = null;

$companies = [];
foreach ($rows as $row) {
    $companies[] = [
        'id' => (int) $row['CompID'],
        'code' => trim($row['CompCode']),
        'name' => $row['CompName'] !== null ? trim($row['CompName']) : '',
        'gstNo' => $row['GstNo'] !== null ? trim($row['GstNo']) : null,
        'panNo' => $row['PanNo'] !== null ? trim($row['PanNo']) : null,
        'station' => $row['Station'] !== null ? trim($row['Station']) : null,
    ];
}

echo json_encode($companies);
