<?php
// GET /check_status.php?id=<registration id>&deviceId=<...>
//
// Reports whether this installation has been activated yet. `ip` is only
// meaningful once `isActive` is true — the onboarding team sets both
// IsActive=1 and IP together once they've provisioned this customer's
// SQL Server, so the app treats "active" as requiring both.
//
// `deviceId` is optional (older clients, or intentionally-unsupported
// platforms, simply won't send one) but when present is checked against
// the row's own DeviceId — each row belongs to exactly one device from
// creation (see register.php), so in normal operation these always
// match; a mismatch means this device isn't the one this row is bound
// to anymore, reported as `deviceMismatch` so the app can show a
// distinct message instead of the generic deactivated one.
//
// `username` is always returned when the row exists (regardless of
// active/deactivated/mismatch) — the app persists it locally
// (DeviceActivationStore.contactName) to greet the customer by name on
// FirmSelectionScreen ("Hi, <name>") without a extra round trip.

require_once __DIR__ . '/config.php';

$id = isset($_GET['id']) ? (int) $_GET['id'] : 0;
if ($id <= 0) {
    send_error(400, 'Invalid or missing id parameter');
}
$deviceId = trim($_GET['deviceId'] ?? '');

$conn = get_mysql_connection();

$stmt = $conn->prepare('SELECT IsActive, IP, DeviceId, Username, Phone, ActivationDate, ExpiryDate, Agent FROM login WHERE ID = ?');
$stmt->execute([$id]);
$row = $stmt->fetch(PDO::FETCH_ASSOC);

if (!$row) {
    $conn = null;
    send_error(404, 'Registration not found');
}

$username = $row['Username'] !== null ? trim($row['Username']) : '';
$phone = $row['Phone'] !== null ? trim($row['Phone']) : '';

if ($deviceId !== '' && $row['DeviceId'] !== null && trim($row['DeviceId']) !== $deviceId) {
    $conn = null;
    echo json_encode([
        'isActive' => false,
        'ip' => null,
        'deviceMismatch' => true,
        'username' => $username !== '' ? $username : null,
    ]);
    exit;
}

$ip = $row['IP'] !== null ? trim($row['IP']) : '';
$isActive = ((int) $row['IsActive']) === 1 && $ip !== '';

// 365-day subscription check — a customer past their ExpiryDate is
// auto-deactivated right here, on the very next cold-start check-in,
// rather than needing a separate cron job. See
// get_authoritative_ist_datetime() for why this isn't just today's
// server-clock date.
if ($isActive && $row['ExpiryDate'] !== null) {
    $today = get_authoritative_ist_datetime()->format('Y-m-d');
    if ($row['ExpiryDate'] < $today) {
        $expireStmt = $conn->prepare('UPDATE login SET IsActive = 0 WHERE ID = ?');
        $expireStmt->execute([$id]);
        $isActive = false;
        $ip = '';
    }
}

$conn = null;

echo json_encode([
    'isActive' => $isActive,
    'ip' => $isActive ? $ip : null,
    'username' => $username !== '' ? $username : null,
    'isAgent' => ($row['Agent'] ?? 'F') === 'T',
    'phone' => $phone !== '' ? $phone : null,
    // Both already selected above for the expiry check itself — surfaced
    // here too so the app can show the real subscription window (User
    // Account screen) without a separate round trip.
    'activationDate' => $isActive ? $row['ActivationDate'] : null,
    'expiryDate' => $isActive ? $row['ExpiryDate'] : null,
]);
