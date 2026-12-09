<?php
// POST /admin_set_agent.php?key=<admin key>
// Body (JSON): {"id": 123, "isAgent": true}
//
// Updates a registration's Agent flag ('T'/'F' in the database) — the
// admin tool's "Agent Wise" toggle, shown next to the Active switch.
// Unrelated to activation status itself, kept in its own endpoint to
// match admin_set_comp_db.php's pattern for single-field updates.

require_once __DIR__ . '/admin_config.php';

require_admin_key();

if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
    send_error(405, 'Only POST is allowed');
}

$body = get_json_body();
$id = isset($body['id']) ? (int) $body['id'] : 0;
if ($id <= 0 || !isset($body['isAgent'])) {
    send_error(400, 'id and isAgent are required');
}

$agent = $body['isAgent'] ? 'T' : 'F';

$conn = get_mysql_connection();
$stmt = $conn->prepare('UPDATE login SET Agent = ? WHERE ID = ?');
$stmt->execute([$agent, $id]);
$conn = null;

echo json_encode(['id' => $id, 'isAgent' => $agent === 'T']);
