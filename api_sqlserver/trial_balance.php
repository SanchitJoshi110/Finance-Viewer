<?php
// GET /trial_balance.php?host=...&db=WSML&financial_year_suffix=20262027&from=2026-04-01&to=2026-07-27
//
// Company-wide trial balance: every account with an opening balance or
// voucher activity in the selected period, netted to its own final
// position — never both a debit and a credit on the same row. For each
// account: sum its period Debit (DC=0) and Credit (DC=1) from
// VoucherDetail<FY>, fold in its opening balance (from
// AccountOpeningBalance<FY>, added to whichever side its own
// DebitOrCredit — 0=Debit, 1=Credit — says), then net debit total against
// credit total. A positive net is a debit balance (shown in the Debit
// column only); negative is a credit balance (shown in the Credit column
// only, as a positive amount); exactly zero is dropped from the list.
// Grand totals are the sum of every account's own column — in a correct
// trial balance these two totals are equal.
//
// Cash In Hand (a fixed AccountID, 100, in every company database here)
// is the one exception to that per-account aggregation: cash vouchers
// (Type='C') don't reliably post an explicit entry against AccountID 100
// itself, so its normal VoucherDetail-based sum can be wrong/empty even
// though real cash moved. Its balance is computed separately instead —
// SUM(IIF(DC=0, -Amount, Amount)) over every Type='C' entry in the
// period, added to its own opening balance — matching how the desktop
// software's own Cash Book derives it. Read-only.

require_once __DIR__ . '/config.php';

const CASH_IN_HAND_ACCOUNT_ID = 100;

$financialYearSuffix = $_GET['financial_year_suffix'] ?? '';
$from = $_GET['from'] ?? '';
$to = $_GET['to'] ?? '';

if (!preg_match('/^\d{8}$/', $financialYearSuffix)) {
    send_error(400, 'Invalid financial year suffix: ' . $financialYearSuffix);
}
if (!preg_match('/^\d{4}-\d{2}-\d{2}$/', $from) || !preg_match('/^\d{4}-\d{2}-\d{2}$/', $to)) {
    send_error(400, 'from/to must be YYYY-MM-DD');
}

$voucherDetailTable = 'VoucherDetail' . $financialYearSuffix;
$openingBalanceTable = 'AccountOpeningBalance' . $financialYearSuffix;

$host = get_requested_host();
$databaseName = get_requested_database_name();
$agentId = get_requested_agent_id();
$conn = get_db_connection($host, $databaseName);

// Cash In Hand is excluded here and computed separately below.
$agentFilter = $agentId !== null ? ' AND a.AgentID = ?' : '';
$stmt = $conn->prepare(
    "SELECT a.AccountID, a.Ac_Head AS AccountName, a.Station,
            ISNULL(v.DebitTotal, 0) AS DebitTotal,
            ISNULL(v.CreditTotal, 0) AS CreditTotal,
            ob.OpeningBalance, ob.DebitOrCredit
     FROM AccountMaster a
     LEFT JOIN (
         SELECT AccountID,
                SUM(CASE WHEN DC = 0 THEN Amount ELSE 0 END) AS DebitTotal,
                SUM(CASE WHEN DC = 1 THEN Amount ELSE 0 END) AS CreditTotal
         FROM $voucherDetailTable
         WHERE fDate BETWEEN ? AND ?
         GROUP BY AccountID
     ) v ON a.AccountID = v.AccountID
     LEFT JOIN $openingBalanceTable ob ON a.AccountID = ob.AccountID
     WHERE a.AccountID <> " . CASH_IN_HAND_ACCOUNT_ID . "
       AND (v.AccountID IS NOT NULL OR (ob.OpeningBalance IS NOT NULL AND ob.OpeningBalance <> 0))
       $agentFilter
     ORDER BY a.Ac_Head ASC"
);
$stmt->execute($agentId !== null ? [$from, $to, $agentId] : [$from, $to]);
$dbRows = $stmt->fetchAll(PDO::FETCH_ASSOC);

$rows = [];
$totalDebit = 0.0;
$totalCredit = 0.0;

foreach ($dbRows as $row) {
    $debitSum = (float) $row['DebitTotal'];
    $creditSum = (float) $row['CreditTotal'];

    if ($row['OpeningBalance'] !== null) {
        $openingBalance = (float) $row['OpeningBalance'];
        // AccountOpeningBalance<FY>.DebitOrCredit: 0 = Debit, 1 = Credit.
        if (((int) $row['DebitOrCredit']) === 0) {
            $debitSum += $openingBalance;
        } else {
            $creditSum += $openingBalance;
        }
    }

    $net = $debitSum - $creditSum;
    if (abs($net) < 0.005) {
        continue; // Nil balance — not shown, matching the desktop report's default.
    }

    $rows[] = [
        'accountId' => (int) $row['AccountID'],
        'accountName' => trim($row['AccountName'] ?? ''),
        'station' => trim($row['Station'] ?? ''),
        'debit' => $net > 0 ? round($net, 2) : 0.0,
        'credit' => $net > 0 ? 0.0 : round(-$net, 2),
    ];
    $totalDebit += $net > 0 ? $net : 0.0;
    $totalCredit += $net > 0 ? 0.0 : -$net;
}

// Cash In Hand — derived from every Type='C' voucher's net effect
// (see file header) instead of its own direct postings. For an Agent
// device, this account only shows up if its own AgentID matches too —
// same rule as every other row above.
if ($agentId !== null) {
    $stmt = $conn->prepare(
        'SELECT Ac_Head AS AccountName, Station FROM AccountMaster WHERE AccountID = ? AND AgentID = ?'
    );
    $stmt->execute([CASH_IN_HAND_ACCOUNT_ID, $agentId]);
} else {
    $stmt = $conn->prepare(
        'SELECT Ac_Head AS AccountName, Station FROM AccountMaster WHERE AccountID = ?'
    );
    $stmt->execute([CASH_IN_HAND_ACCOUNT_ID]);
}
$cashAccount = $stmt->fetch(PDO::FETCH_ASSOC);

if ($cashAccount) {
    $stmt = $conn->prepare(
        "SELECT OpeningBalance, DebitOrCredit FROM $openingBalanceTable WHERE AccountID = ?"
    );
    $stmt->execute([CASH_IN_HAND_ACCOUNT_ID]);
    $cashOpening = $stmt->fetch(PDO::FETCH_ASSOC);

    $stmt = $conn->prepare(
        "SELECT SUM(CASE WHEN DC = 0 THEN -Amount ELSE Amount END) AS QueryBal
         FROM $voucherDetailTable
         WHERE Type = 'C' AND fDate BETWEEN ? AND ?"
    );
    $stmt->execute([$from, $to]);
    $queryBal = (float) ($stmt->fetch(PDO::FETCH_ASSOC)['QueryBal'] ?? 0.0);

    $signedOpening = 0.0;
    if ($cashOpening && $cashOpening['OpeningBalance'] !== null) {
        $openingBalance = (float) $cashOpening['OpeningBalance'];
        $signedOpening = ((int) $cashOpening['DebitOrCredit']) === 0 ? $openingBalance : -$openingBalance;
    }

    $net = $signedOpening + $queryBal;
    if (abs($net) >= 0.005) {
        $rows[] = [
            'accountId' => CASH_IN_HAND_ACCOUNT_ID,
            'accountName' => trim($cashAccount['AccountName'] ?? ''),
            'station' => trim($cashAccount['Station'] ?? ''),
            'debit' => $net > 0 ? round($net, 2) : 0.0,
            'credit' => $net > 0 ? 0.0 : round(-$net, 2),
        ];
        $totalDebit += $net > 0 ? $net : 0.0;
        $totalCredit += $net > 0 ? 0.0 : -$net;
    }
}
$conn = null;

usort($rows, function ($a, $b) {
    return strcasecmp($a['accountName'], $b['accountName']);
});

echo json_encode([
    'rows' => $rows,
    'totalDebit' => round($totalDebit, 2),
    'totalCredit' => round($totalCredit, 2),
]);
