<?php
// GET /financial_years.php
//
// Returns all financial years from the fYear table, newest first.
// isDefault is true when Def == ID (the current year's Def column equals
// its own ID; all other rows have Def = 0) — same convention as
// SqlServerFinancialYearRepository.

require_once __DIR__ . '/config.php';

$host = get_requested_host();
$databaseName = get_requested_database_name();
$conn = get_db_connection($host, $databaseName);

$stmt = $conn->query(
    "SELECT ID, fYear,
            CONVERT(char(10), dtFrom, 120) AS dtFrom,
            CONVERT(char(10), dtTo, 120) AS dtTo,
            Def
     FROM fYear
     ORDER BY fYear DESC"
);
$rows = $stmt->fetchAll(PDO::FETCH_ASSOC);
$conn = null;

$years = [];
foreach ($rows as $row) {
    $id = (int) $row['ID'];
    $years[] = [
        'id' => $id,
        'label' => $row['fYear'],
        'dtFrom' => $row['dtFrom'],
        'dtTo' => $row['dtTo'],
        'isDefault' => ((int) $row['Def']) === $id,
    ];
}

echo json_encode($years);
