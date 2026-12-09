<?php
// GET /connectivity_check.php?host=...
//
// Startup connectivity probe — tries to open a connection to this
// installation's assigned SQL Server host, against the fixed 'Company'
// database (always reachable, same as companies.php — doesn't require a
// firm to have been selected yet, so this can run as early as Splash).
// No query is run; opening the connection is the whole test.
// get_db_connection() already sends its own error response and exits on
// failure, so a failed connection needs no extra handling here — reusing
// the exact same connection helper every other endpoint uses, so
// "reachable via this endpoint" reliably means "reachable everywhere
// else too." Read-only, touches nothing.

require_once __DIR__ . '/config.php';

$host = get_requested_host();
$conn = get_db_connection($host, 'Company');
$conn = null;

echo json_encode(['connected' => true]);
