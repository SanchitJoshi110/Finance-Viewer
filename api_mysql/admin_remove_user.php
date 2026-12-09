<?php
// POST /admin_remove_user.php?key=<admin key>
// Body (JSON): {"id": 123}
//
// Soft-deletes a registration: sets IsRemoved = 1 and IsActive = 0
// together — removal also revokes access, so a customer using this
// device when it's removed gets logged out (check_status.php already
// reports IsActive=0 as deactivated) rather than continuing to work
// while just being hidden from admin_tool. The row itself is kept in
// the database as a record — nothing is actually deleted — but
// admin_list_registrations.php excludes it from every future response,
// so it permanently disappears from admin_tool's UI. Irreversible from
// the app's side by design (no "restore" endpoint); undoing this
// requires editing the database directly.

require_once __DIR__ . '/admin_config.php';

require_admin_key();

if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
    send_error(405, 'Only POST is allowed');
}

$body = get_json_body();
$id = isset($body['id']) ? (int) $body['id'] : 0;
if ($id <= 0) {
    send_error(400, 'id is required');
}

$conn = get_mysql_connection();

$stmt = $conn->prepare('UPDATE login SET IsRemoved = 1, IsActive = 0 WHERE ID = ?');
$stmt->execute([$id]);

if ($stmt->rowCount() === 0) {
    $checkStmt = $conn->prepare('SELECT ID FROM login WHERE ID = ?');
    $checkStmt->execute([$id]);
    if (!$checkStmt->fetch()) {
        $conn = null;
        send_error(404, 'Registration not found');
    }
}

$conn = null;
echo json_encode(['id' => $id, 'removed' => true]);
