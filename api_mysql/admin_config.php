<?php
// Shared setup for the internal admin endpoints (admin_list_registrations.php,
// admin_set_status.php) used only by the team's MultiPro Activation Manager
// tool (admin_tool/) — never called by the customer-facing app.
//
// There's no login screen in that tool, so this key is the only thing
// stopping an arbitrary caller from listing every customer's details or
// activating/deactivating one directly via the URL. It's baked into the
// admin tool as a constant (see admin_tool/lib/config/admin_api_config.dart)
// rather than typed in by the team.

require_once __DIR__ . '/config.php';

const ADMIN_API_KEY = 'CHANGE_ME_ADMIN_API_KEY';

function require_admin_key(): void
{
    $key = $_GET['key'] ?? '';
    if (!hash_equals(ADMIN_API_KEY, $key)) {
        send_error(403, 'Invalid or missing key parameter');
    }
}
