<?php
// POST /register.php
// Body (JSON): {"compName": "...", "userName": "...", "phone": "9999999999",
//               "deviceId": "...", "platform": "Android"}
//
// Each row represents one specific device's activation, not "one
// customer" — uniqueness is (Phone, DeviceId), not Phone alone, so the
// same customer can have several simultaneously-active devices (e.g.
// their phone and their Windows PC), each independently approved.
//
// Phone number alone still guards identity: a different name on an
// already-known phone number is rejected outright (one phone number
// can't be shared by two different people/companies), regardless of
// device. Given a matching name (or no row for this phone at all):
//   - (Phone, DeviceId) already exists -> this exact device
//     reconnecting (reinstall, etc.) -> returns that row's current
//     status, same as before.
//   - No row for this (Phone, DeviceId) -> a device the account has
//     never seen before (first-ever, or an additional device for a
//     known customer) -> inserts a new row, IsActive=0, IP left NULL —
//     goes through the exact same pending-activation review as any
//     first-time signup, independently of any other device's status.

require_once __DIR__ . '/config.php';

if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
    send_error(405, 'Only POST is allowed');
}

$body = get_json_body();
$compName = trim($body['compName'] ?? '');
$userName = trim($body['userName'] ?? '');
$phone = trim($body['phone'] ?? '');
$deviceId = trim($body['deviceId'] ?? '');
$platform = trim($body['platform'] ?? '');

if ($compName === '' || $userName === '') {
    send_error(400, 'compName and userName are required');
}
if (!preg_match('/^\d{10}$/', $phone)) {
    send_error(400, 'phone must be exactly 10 digits');
}
if ($deviceId === '') {
    send_error(400, 'deviceId is required');
}

$conn = get_mysql_connection();

// Identity check: any existing row for this phone, regardless of device,
// must belong to the same name.
$stmt = $conn->prepare('SELECT Username FROM login WHERE Phone = ? LIMIT 1');
$stmt->execute([$phone]);
$anyRowForPhone = $stmt->fetch(PDO::FETCH_ASSOC);

if ($anyRowForPhone && strcasecmp(trim($anyRowForPhone['Username']), $userName) !== 0) {
    $conn = null;
    send_error(409, 'This phone number is already registered under a different name.');
}

// Same (phone, device) pair already on file?
$stmt = $conn->prepare('SELECT ID, IsActive, IP FROM login WHERE Phone = ? AND DeviceId = ?');
$stmt->execute([$phone, $deviceId]);
$existingRow = $stmt->fetch(PDO::FETCH_ASSOC);

if ($existingRow) {
    $ip = $existingRow['IP'] !== null ? trim($existingRow['IP']) : '';
    $isActive = ((int) $existingRow['IsActive']) === 1 && $ip !== '';
    $conn = null;

    echo json_encode([
        'id' => (int) $existingRow['ID'],
        'existing' => true,
        'isActive' => $isActive,
        'ip' => $isActive ? $ip : null,
    ]);
    exit;
}

$stmt = $conn->prepare(
    'INSERT INTO login (CompName, Username, Phone, IsActive, DeviceId, Platform) VALUES (?, ?, ?, 0, ?, ?)'
);
$stmt->execute([$compName, $userName, $phone, $deviceId, $platform]);
$id = (int) $conn->lastInsertId();
$conn = null;

echo json_encode(['id' => $id, 'existing' => false, 'isActive' => false, 'ip' => null]);
