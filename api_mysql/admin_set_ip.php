<?php
// POST /admin_set_ip.php?key=<admin key>
// Body (JSON): {"id": 123, "ip": "122.176.20.126"}
//
// Updates a registration's IP column directly, independent of the
// activate/deactivate toggle — shown/edited only on the admin tool's All
// Users screen. Separate from admin_set_status.php (which also writes
// IP, but only as part of activating a device) so an admin can correct
// an already-active device's assigned SQL Server IP without touching its
// active status.

require_once __DIR__ . '/admin_config.php';

require_admin_key();

if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
    send_error(405, 'Only POST is allowed');
}

$body = get_json_body();
$id = isset($body['id']) ? (int) $body['id'] : 0;
if ($id <= 0 || !isset($body['ip'])) {
    send_error(400, 'id and ip are required');
}

$ip = trim((string) $body['ip']);
if ($ip !== '' && !filter_var($ip, FILTER_VALIDATE_IP, FILTER_FLAG_IPV4)) {
    send_error(400, 'ip must be a valid IPv4 address');
}

$conn = get_mysql_connection();
$stmt = $conn->prepare('UPDATE login SET IP = ? WHERE ID = ?');
$stmt->execute([$ip, $id]);
$conn = null;

echo json_encode(['id' => $id, 'ip' => $ip]);
