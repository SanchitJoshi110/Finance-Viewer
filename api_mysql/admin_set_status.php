<?php
// POST /admin_set_status.php?key=<admin key>
// Body (JSON): {"id": 123, "isActive": true, "ip": "1.2.3.4"}   (ip optional)
//
// Updates a registration's IsActive flag — used by both admin_tool
// screens: Pending Activations always sends `ip` together with
// isActive:true (the "activate" action sets both at once); All Users'
// toggle sends isActive alone, leaving IP untouched either direction —
// matching how the customer app already tells "never activated" apart
// from "revoked" by whether an IP was ever assigned (see
// DeviceActivationStore/PendingActivationScreen in the main app).

require_once __DIR__ . '/admin_config.php';

require_admin_key();

if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
    send_error(405, 'Only POST is allowed');
}

$body = get_json_body();
$id = isset($body['id']) ? (int) $body['id'] : 0;
if ($id <= 0 || !isset($body['isActive'])) {
    send_error(400, 'id and isActive are required');
}

$isActive = $body['isActive'] ? 1 : 0;
$ip = array_key_exists('ip', $body) ? trim((string) $body['ip']) : null;

$conn = get_mysql_connection();

// Activating (not deactivating) stamps a fresh 365-day subscription
// window from *right now* — every activation resets it, including a
// reactivation after a manual deactivation. Deactivating leaves the
// existing dates untouched (a historical record of when this device's
// current window started/ends, even while inactive).
if ($isActive === 1) {
    $now = get_authoritative_ist_datetime();
    $activationDate = $now->format('Y-m-d');
    $expiryDate = (clone $now)->modify('+365 days')->format('Y-m-d');

    if ($ip !== null) {
        $stmt = $conn->prepare('UPDATE login SET IsActive = ?, IP = ?, ActivationDate = ?, ExpiryDate = ? WHERE ID = ?');
        $stmt->execute([$isActive, $ip, $activationDate, $expiryDate, $id]);
    } else {
        $stmt = $conn->prepare('UPDATE login SET IsActive = ?, ActivationDate = ?, ExpiryDate = ? WHERE ID = ?');
        $stmt->execute([$isActive, $activationDate, $expiryDate, $id]);
    }
} elseif ($ip !== null) {
    $stmt = $conn->prepare('UPDATE login SET IsActive = ?, IP = ? WHERE ID = ?');
    $stmt->execute([$isActive, $ip, $id]);
} else {
    $stmt = $conn->prepare('UPDATE login SET IsActive = ? WHERE ID = ?');
    $stmt->execute([$isActive, $id]);
}

if ($stmt->rowCount() === 0) {
    // Not necessarily an error (setting the same value twice matches 0
    // rows too), but a genuinely missing id is worth distinguishing.
    $checkStmt = $conn->prepare('SELECT ID FROM login WHERE ID = ?');
    $checkStmt->execute([$id]);
    if (!$checkStmt->fetch()) {
        $conn = null;
        send_error(404, 'Registration not found');
    }
}

$conn = null;
echo json_encode(['id' => $id, 'isActive' => (bool) $isActive]);
