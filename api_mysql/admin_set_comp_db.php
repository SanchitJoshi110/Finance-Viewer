<?php
// POST /admin_set_comp_db.php?key=<admin key>
// Body (JSON): {"id": 123, "compDb": "WSML"}
//
// Updates a registration's compDb column — shown/edited only on the
// admin tool's All Users screen. Separate from admin_set_status.php
// since this is an unrelated field (the firm's SQL Server database
// name), not part of activation status.

require_once __DIR__ . '/admin_config.php';

require_admin_key();

if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
    send_error(405, 'Only POST is allowed');
}

$body = get_json_body();
$id = isset($body['id']) ? (int) $body['id'] : 0;
if ($id <= 0 || !isset($body['compDb'])) {
    send_error(400, 'id and compDb are required');
}

$compDb = trim((string) $body['compDb']);

$conn = get_mysql_connection();
$stmt = $conn->prepare('UPDATE login SET compDb = ? WHERE ID = ?');
$stmt->execute([$compDb, $id]);
$conn = null;

echo json_encode(['id' => $id, 'compDb' => $compDb]);
