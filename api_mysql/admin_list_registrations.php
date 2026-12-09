<?php
// GET /admin_list_registrations.php?key=<admin key>
//
// Returns every non-removed row from `login`, for the team's admin tool
// to split into "Pending Activations" (isActive: false) and "All Users"
// locally — same fetch-everything-and-filter-client-side pattern already
// used by companies.php for the firm list. IsRemoved=1 rows (see
// admin_remove_user.php) are permanently excluded here — a soft delete,
// the row itself is kept for records, just never surfaced to the admin
// tool again.

require_once __DIR__ . '/admin_config.php';

require_admin_key();

$conn = get_mysql_connection();

// Self-healing 365-day expiry check, same as check_status.php but in
// bulk — so a user's card in All Users/Pending Activations shows
// correctly as expired even if that device hasn't itself checked in
// (been opened) since crossing its ExpiryDate.
$today = get_authoritative_ist_datetime()->format('Y-m-d');
$expireStmt = $conn->prepare('UPDATE login SET IsActive = 0 WHERE IsActive = 1 AND ExpiryDate IS NOT NULL AND ExpiryDate < ?');
$expireStmt->execute([$today]);

$stmt = $conn->query('SELECT ID, CompName, Username, Phone, Agent, IsActive, IP, compDb, DeviceId, Platform, ActivationDate, ExpiryDate FROM login WHERE IsRemoved = 0 ORDER BY ID DESC');
$rows = $stmt->fetchAll(PDO::FETCH_ASSOC);
$conn = null;

$registrations = [];
foreach ($rows as $row) {
    $ip = $row['IP'] !== null ? trim($row['IP']) : '';
    $compDb = $row['compDb'] !== null ? trim($row['compDb']) : '';
    $deviceId = $row['DeviceId'] !== null ? trim($row['DeviceId']) : '';
    $platform = $row['Platform'] !== null ? trim($row['Platform']) : '';
    $registrations[] = [
        'id' => (int) $row['ID'],
        'compName' => $row['CompName'] ?? '',
        'username' => $row['Username'] ?? '',
        'phone' => $row['Phone'] ?? '',
        'isAgent' => ($row['Agent'] ?? 'F') === 'T',
        'isActive' => ((int) $row['IsActive']) === 1,
        'ip' => $ip !== '' ? $ip : null,
        'compDb' => $compDb !== '' ? $compDb : null,
        'deviceId' => $deviceId !== '' ? $deviceId : null,
        'platform' => $platform !== '' ? $platform : null,
        'activationDate' => $row['ActivationDate'] ?? null,
        'expiryDate' => $row['ExpiryDate'] ?? null,
    ];
}

echo json_encode($registrations);
