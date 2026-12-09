<?php
// GET /statement.php?account_id=2314&financial_year_suffix=20262027&from=2026-04-01&to=2026-07-27
//
// Ports the exact logic of lib/services/sql_server_statement_repository.dart
// to PHP: DC/DebitOrCredit convention 0=Debit, 1=Credit; opening balance
// carried forward from all transactions dated before the selected period;
// opening balance folded into totalDebit/totalCredit; per-year table names
// built from financial_year_suffix. Read-only.

require_once __DIR__ . '/config.php';

$accountId = isset($_GET['account_id']) ? (int) $_GET['account_id'] : 0;
$financialYearSuffix = $_GET['financial_year_suffix'] ?? '';
$from = $_GET['from'] ?? '';
$to = $_GET['to'] ?? '';

if (!preg_match('/^\d{8}$/', $financialYearSuffix)) {
    send_error(400, 'Invalid financial year suffix: ' . $financialYearSuffix);
}
if (!preg_match('/^\d{4}-\d{2}-\d{2}$/', $from) || !preg_match('/^\d{4}-\d{2}-\d{2}$/', $to)) {
    send_error(400, 'from/to must be YYYY-MM-DD');
}

$openingBalanceTable = 'AccountOpeningBalance' . $financialYearSuffix;
$voucherDetailTable = 'VoucherDetail' . $financialYearSuffix;

$host = get_requested_host();
$databaseName = get_requested_database_name();
$agentId = get_requested_agent_id();
$conn = get_db_connection($host, $databaseName);

if ($agentId !== null) {
    $stmt = $conn->prepare(
        'SELECT AccountID, Ac_Head, AccountNo, Bank, Station,
                Address, BankAc
         FROM AccountMaster WHERE AccountID = ? AND AgentID = ?'
    );
    $stmt->execute([$accountId, $agentId]);
} else {
    $stmt = $conn->prepare(
        'SELECT AccountID, Ac_Head, AccountNo, Bank, Station,
                Address, BankAc
         FROM AccountMaster WHERE AccountID = ?'
    );
    $stmt->execute([$accountId]);
}
$account = $stmt->fetch(PDO::FETCH_ASSOC);

if (!$account) {
    // An Agent device requesting an accountId outside its own AgentID
    // scope lands here too (the AND AgentID = ? above simply matches no
    // row) — same "not found" response either way, no separate
    // "forbidden" case needed.
    send_error(404, 'Account not found');
}

$stmt = $conn->prepare(
    "SELECT OpeningBalance, DebitOrCredit FROM $openingBalanceTable WHERE AccountID = ?"
);
$stmt->execute([$accountId]);
$opening = $stmt->fetch(PDO::FETCH_ASSOC);

$fyOpeningBalance = $opening ? (float) $opening['OpeningBalance'] : 0.0;
// AccountOpeningBalance<FY>.DebitOrCredit: 0 = Debit, 1 = Credit.
$fyOpeningIsDebit = !$opening || ((int) $opening['DebitOrCredit']) === 0;

// Carry forward every transaction dated before the selected period, so
// changing the date range shows the running balance as of that date
// rather than always the fixed financial-year opening balance.
$stmt = $conn->prepare(
    "SELECT
        SUM(CASE WHEN DC = 0 THEN Amount ELSE 0 END) AS PriorDebit,
        SUM(CASE WHEN DC = 1 THEN Amount ELSE 0 END) AS PriorCredit
     FROM $voucherDetailTable
     WHERE AccountID = ? AND fDate < ?"
);
$stmt->execute([$accountId, $from]);
$prior = $stmt->fetch(PDO::FETCH_ASSOC);
$priorDebit = $prior && $prior['PriorDebit'] !== null ? (float) $prior['PriorDebit'] : 0.0;
$priorCredit = $prior && $prior['PriorCredit'] !== null ? (float) $prior['PriorCredit'] : 0.0;

$carriedSigned = ($fyOpeningIsDebit ? $fyOpeningBalance : -$fyOpeningBalance) + $priorDebit - $priorCredit;
$openingBalance = abs($carriedSigned);
$openingIsDebit = $carriedSigned >= 0;

$stmt = $conn->prepare(
    "SELECT CONVERT(char(10), fDate, 120) AS fDate, fNar, Amount, DC
     FROM $voucherDetailTable
     WHERE AccountID = ? AND fDate BETWEEN ? AND ?
     ORDER BY fDate ASC, BillNo ASC, fVID ASC, fSno ASC"
);
$stmt->execute([$accountId, $from, $to]);
$voucherRows = $stmt->fetchAll(PDO::FETCH_ASSOC);
$conn = null;

$runningSigned = $openingIsDebit ? $openingBalance : -$openingBalance;
$totalDebit = $openingIsDebit ? $openingBalance : 0.0;
$totalCredit = $openingIsDebit ? 0.0 : $openingBalance;

$entries = [[
    'date' => $from,
    'particulars' => "Opening Balance\nBROUGHT FORWARD",
    'amount' => round($openingBalance, 2),
    'type' => $openingIsDebit ? 'D' : 'C',
    'runningBalance' => round($openingBalance, 2),
    'runningBalanceType' => $openingIsDebit ? 'DR' : 'CR',
]];

foreach ($voucherRows as $row) {
    $amount = (float) $row['Amount'];
    // VoucherDetail<FY>.DC: 0 = Debit, 1 = Credit.
    $isDebit = ((int) $row['DC']) === 0;

    $runningSigned += $isDebit ? $amount : -$amount;
    if ($isDebit) {
        $totalDebit += $amount;
    } else {
        $totalCredit += $amount;
    }

    $entries[] = [
        'date' => $row['fDate'],
        'particulars' => $row['fNar'] ?? '',
        'amount' => round($amount, 2),
        'type' => $isDebit ? 'D' : 'C',
        'runningBalance' => round(abs($runningSigned), 2),
        'runningBalanceType' => $runningSigned >= 0 ? 'DR' : 'CR',
    ];
}

echo json_encode([
    'accountHolder' => $account['Ac_Head'] ?? '',
    'accountSubtitle' => ($account['AccountNo'] ?? '') . ' / ' . ($account['Station'] ?? ''),
    'periodFrom' => $from,
    'periodTo' => $to,
    'openingBalance' => round($openingBalance, 2),
    'openingBalanceType' => $openingIsDebit ? 'DR' : 'CR',
    'entries' => $entries,
    'totalDebit' => round($totalDebit, 2),
    'totalCredit' => round($totalCredit, 2),
    'closingBalance' => round(abs($runningSigned), 2),
    'closingBalanceType' => $runningSigned >= 0 ? 'DR' : 'CR',
    'address' => $account['Address'] ?? '',
    'station' => $account['Station'] ?? '',
    'ifscCode' => $account['AccountNo'] ?? '',
    'bankAccountNumber' => $account['BankAc'] ?? '',
]);
