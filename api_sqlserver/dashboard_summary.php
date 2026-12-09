<?php
// GET /dashboard_summary.php?host=...&db=WSML&financial_year_suffix=20262027&as_of=2026-09-11
//
// Two company-wide aggregates for the Home dashboard, both read-only:
//
// 1. Net Receivable Balance — every account in AccountMaster's "PARTY
//    ACCOUNT" group (GroupID = 1; verified live against WSML: 1,540 of
//    ~1,847 accounts, real trading-party names, distinct from Cash/Bank/
//    Capital/Expense groups), netted exactly the way trial_balance.php
//    already computes each account's own balance (opening balance from
//    AccountOpeningBalance<FY>, folded onto whichever side its own
//    DebitOrCredit says, plus this period's VoucherDetail<FY> activity),
//    then summed company-wide from the financial year's start through
//    `as_of` (normally today) into one net Debit/Credit figure. This is
//    NOT the same as AccountMaster.CB, which is dead data everywhere
//    (verified: every row in WSML is NULL or exactly 0).
//
// 2. Items under reorder level — ItemMaster rows with a real
//    MinStockLevel set (> 0) whose current stock (ItemOpeningBalance<FY>
//    + net Receive-minus-Issue movement across BillDetailInfo<FY> — the
//    exact same formula closing_stock.php already uses per item) is
//    below that level, counted across the whole catalog instead of one
//    page.

require_once __DIR__ . '/config.php';

$financialYearSuffix = $_GET['financial_year_suffix'] ?? '';
$asOf = $_GET['as_of'] ?? '';
$fyStart = $_GET['fy_start'] ?? '';

if (!preg_match('/^\d{8}$/', $financialYearSuffix)) {
    send_error(400, 'Invalid financial year suffix: ' . $financialYearSuffix);
}
if (!preg_match('/^\d{4}-\d{2}-\d{2}$/', $asOf) || !preg_match('/^\d{4}-\d{2}-\d{2}$/', $fyStart)) {
    send_error(400, 'fy_start/as_of must be YYYY-MM-DD');
}

const PARTY_ACCOUNT_GROUP_ID = 1;

$voucherDetailTable = 'VoucherDetail' . $financialYearSuffix;
$openingBalanceTable = 'AccountOpeningBalance' . $financialYearSuffix;
$itemOpeningTable = 'ItemOpeningBalance' . $financialYearSuffix;
$billDetailTable = 'BillDetailInfo' . $financialYearSuffix;

$host = get_requested_host();
$databaseName = get_requested_database_name();
$agentId = get_requested_agent_id();
$conn = get_db_connection($host, $databaseName);

// --- Net Receivable Balance (PARTY ACCOUNT group only) ---
// An Agent device only ever sees the receivable position of accounts
// assigned to them, same restriction as trial_balance.php/bills.php.
$agentFilter = $agentId !== null ? ' AND a.AgentID = ?' : '';
$stmt = $conn->prepare(
    "SELECT ISNULL(v.DebitTotal, 0) AS DebitTotal, ISNULL(v.CreditTotal, 0) AS CreditTotal,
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
     WHERE a.GroupID = " . PARTY_ACCOUNT_GROUP_ID . "
       AND (v.AccountID IS NOT NULL OR (ob.OpeningBalance IS NOT NULL AND ob.OpeningBalance <> 0))
       $agentFilter"
);
$stmt->execute($agentId !== null ? [$fyStart, $asOf, $agentId] : [$fyStart, $asOf]);
$partyRows = $stmt->fetchAll(PDO::FETCH_ASSOC);

$netReceivable = 0.0;
foreach ($partyRows as $row) {
    $debitSum = (float) $row['DebitTotal'];
    $creditSum = (float) $row['CreditTotal'];
    if ($row['OpeningBalance'] !== null) {
        $openingBalance = (float) $row['OpeningBalance'];
        if (((int) $row['DebitOrCredit']) === 0) {
            $debitSum += $openingBalance;
        } else {
            $creditSum += $openingBalance;
        }
    }
    $netReceivable += $debitSum - $creditSum;
}

// --- Items under reorder level ---
$stmt = $conn->prepare(
    "SELECT COUNT(*) AS ReorderCount FROM (
        SELECT m.ItemID,
               ISNULL(ob.OpeningBalance, 0) + ISNULL(mv.TotalReceive, 0) - ISNULL(mv.TotalIssue, 0) AS Stock,
               m.MinStockLevel
        FROM ItemMaster m
        LEFT JOIN $itemOpeningTable ob ON m.ItemID = ob.ItemID
        LEFT JOIN (
            SELECT ItemID,
                   SUM(CASE WHEN FIR = 'R' THEN Qnty ELSE 0 END) AS TotalReceive,
                   SUM(CASE WHEN FIR = 'I' THEN Qnty ELSE 0 END) AS TotalIssue
            FROM $billDetailTable
            GROUP BY ItemID
        ) mv ON m.ItemID = mv.ItemID
        WHERE m.MinStockLevel > 0
     ) x
     WHERE x.Stock < x.MinStockLevel"
);
$stmt->execute();
$reorderCount = (int) ($stmt->fetch(PDO::FETCH_ASSOC)['ReorderCount'] ?? 0);
$conn = null;

echo json_encode([
    'netReceivableBalance' => round(abs($netReceivable), 2),
    'netReceivableBalanceType' => $netReceivable >= 0 ? 'DR' : 'CR',
    'itemsUnderReorderCount' => $reorderCount,
]);
