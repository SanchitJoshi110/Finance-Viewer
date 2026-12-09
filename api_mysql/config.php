<?php
// DB connection for the registration/activation API — a separate MySQL
// database from the SQL Server business-data API (api_sqlserver/). This
// one only ever touches the `login` table in `sanjos_test` on the dev
// machine's own local MySQL: registering a new installation and checking
// whether it's been activated yet (see register.php, check_status.php).

header('Access-Control-Allow-Origin: *');
header('Access-Control-Allow-Methods: GET, POST, OPTIONS');
header('Access-Control-Allow-Headers: Content-Type');
header('Content-Type: application/json; charset=utf-8');

if ($_SERVER['REQUEST_METHOD'] === 'OPTIONS') {
    http_response_code(204);
    exit;
}

const DB_HOST = '127.0.0.1';
const DB_PORT = 3306;
const DB_NAME = 'sanjos_test';
const DB_USER = 'root';
const DB_PASS = '';

function get_mysql_connection(): PDO
{
    try {
        return new PDO(
            'mysql:host=' . DB_HOST . ';port=' . DB_PORT . ';dbname=' . DB_NAME . ';charset=utf8mb4',
            DB_USER,
            DB_PASS,
            [PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION]
        );
    } catch (PDOException $e) {
        http_response_code(500);
        echo json_encode(['error' => 'Database connection failed: ' . $e->getMessage()]);
        exit;
    }
}

function send_error(int $statusCode, string $message): void
{
    http_response_code($statusCode);
    echo json_encode(['error' => $message]);
    exit;
}

// Reads the JSON request body sent by http.post(...).
function get_json_body(): array
{
    $body = json_decode(file_get_contents('php://input'), true);
    return is_array($body) ? $body : [];
}

// Returns "right now" in Indian Standard Time, from a source nothing on
// this app's side (this PHP server's own clock/timezone config, the
// admin's device, or the customer's device) can influence — the 365-day
// subscription window is anchored to whatever this function returns at
// activation time, and re-checked against it on every status check, so
// it has to be trustworthy independent of all three.
//
// Does this by reading the `Date:` response header from a well-known,
// always-on HTTPS host (Google, then Cloudflare, then Microsoft as
// fallbacks) — every HTTP server stamps that header with its own
// accurate clock, so this is effectively free, dependency-free NTP. Only
// if literally all three are unreachable (this server having no outbound
// internet at all) does it fall back to the server's own clock, purely
// so activation/expiry checks never hard-fail outright.
function get_authoritative_ist_datetime(): DateTime
{
    static $cached = null;
    if ($cached !== null) {
        return clone $cached;
    }

    $trustedHosts = ['https://www.google.com', 'https://www.cloudflare.com', 'https://www.microsoft.com'];

    foreach ($trustedHosts as $url) {
        $ch = curl_init($url);
        curl_setopt_array($ch, [
            CURLOPT_NOBODY => true,
            CURLOPT_HEADER => true,
            CURLOPT_RETURNTRANSFER => true,
            CURLOPT_TIMEOUT => 5,
            CURLOPT_SSL_VERIFYPEER => true,
        ]);
        $response = curl_exec($ch);
        $failed = curl_errno($ch) !== 0 || $response === false;
        curl_close($ch);

        if ($failed) {
            continue;
        }

        if (preg_match('/^Date:\s*(.+)$/mi', $response, $matches)) {
            try {
                $utc = new DateTime(trim($matches[1]), new DateTimeZone('UTC'));
                $utc->setTimezone(new DateTimeZone('Asia/Kolkata'));
                $cached = $utc;
                return clone $utc;
            } catch (Exception $e) {
                continue;
            }
        }
    }

    // Last-resort fallback: only reached if every trusted host above was
    // unreachable (e.g. this server has no outbound internet at all).
    $fallback = new DateTime('now', new DateTimeZone('UTC'));
    $fallback->setTimezone(new DateTimeZone('Asia/Kolkata'));
    $cached = $fallback;
    return clone $fallback;
}
