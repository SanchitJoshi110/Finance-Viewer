<?php
// GET /invoice_print.php?host=...&db=WSM&financial_year_suffix=20232024&bill_id=1114
//
// Everything needed to reproduce the desktop software's own printed tax
// invoice layout: the firm's own letterhead details (from the fixed
// 'Company' database's CmpData, matched by CompCode — the same
// convention as companies.php), this bill's header/summary fields (from
// BillMainInfo<FY>), its line items (from BillDetailInfo<FY> — a
// superset of what bill_detail.php already selects, adding Code and
// NWeight), and a per-HSN-code GST breakdown grouped from those same
// line items. Read-only.

require_once __DIR__ . '/config.php';

$financialYearSuffix = $_GET['financial_year_suffix'] ?? '';
$billId = isset($_GET['bill_id']) ? (int) $_GET['bill_id'] : 0;

if (!preg_match('/^\d{8}$/', $financialYearSuffix)) {
    send_error(400, 'Invalid financial year suffix: ' . $financialYearSuffix);
}
if ($billId <= 0) {
    send_error(400, 'Invalid or missing bill_id parameter');
}

$billMainTable = 'BillMainInfo' . $financialYearSuffix;
$billDetailTable = 'BillDetailInfo' . $financialYearSuffix;

$host = get_requested_host();
$databaseName = get_requested_database_name();

// The firm's own letterhead details live in the fixed 'Company' database
// (see companies.php), not the firm's own database — a separate
// connection, same host.
$companyConn = get_db_connection($host, 'Company');
$stmt = $companyConn->prepare(
    'SELECT CompName, CompAddress1, CompAddress2, Station, State, Pincode,
            Mobile1, Mobile2, GstNo, MSMENO, Slogan, BankAC, BankAC1
     FROM CmpData WHERE CompCode = ?'
);
$stmt->execute([$databaseName]);
$company = $stmt->fetch(PDO::FETCH_ASSOC);
$companyConn = null;

if (!$company) {
    send_error(404, 'Company not found');
}

$conn = get_db_connection($host, $databaseName);

$stmt = $conn->prepare(
    "SELECT PDOCNO, BillNo, BillDate, AccountName, Address1, Address2,
            GSTSTATE, GSTSTATEID, OrderNo, OrdDated, GrNo, GrDated,
            NoOfPkg, DocThrough,
            TAmt, DiscMark, DiscPer, Disc,
            DiscMark1, DiscPer1, Disc1,
            DiscMark2, DiscPer2, Disc2,
            DiscMark3, DiscPer3, Disc3,
            Postage, Cartage, Freight, ROAmt, NAmt
     FROM $billMainTable WHERE BillID = ?"
);
$stmt->execute([$billId]);
$bill = $stmt->fetch(PDO::FETCH_ASSOC);

if (!$bill) {
    $conn = null;
    send_error(404, 'Bill not found');
}

$stmt = $conn->prepare(
    "SELECT d.SrNo, d.Code, d.Description, d.NWeight, d.Qnty, u.Unit AS UnitText, d.rate, d.Amt
     FROM $billDetailTable d
     LEFT JOIN UnitMaster u ON d.UnitID = u.UnitID
     WHERE d.BillID = ?
     ORDER BY d.SrNo ASC"
);
$stmt->execute([$billId]);
$itemRows = $stmt->fetchAll(PDO::FETCH_ASSOC);

$stmt = $conn->prepare(
    "SELECT HsnCode,
            SUM(ISNULL(AssAmt, Amt)) AS TaxableVal,
            MAX(CGstRate) AS CGstRate, SUM(CGstAmt) AS CGstAmt,
            MAX(SGstRate) AS SGstRate, SUM(SGstAmt) AS SGstAmt,
            MAX(IGstRate) AS IGstRate, SUM(IGstAmt) AS IGstAmt
     FROM $billDetailTable
     WHERE BillID = ? AND HsnCode IS NOT NULL AND LTRIM(RTRIM(HsnCode)) <> ''
     GROUP BY HsnCode
     ORDER BY HsnCode ASC"
);
$stmt->execute([$billId]);
$hsnRows = $stmt->fetchAll(PDO::FETCH_ASSOC);
$conn = null;

$items = [];
foreach ($itemRows as $row) {
    $items[] = [
        'srNo' => $row['SrNo'] !== null ? (int) $row['SrNo'] : 0,
        'code' => trim($row['Code'] ?? ''),
        'description' => trim($row['Description'] ?? ''),
        'weight' => $row['NWeight'] !== null ? round((float) $row['NWeight'], 3) : 0.0,
        'qnty' => (float) $row['Qnty'],
        'unit' => trim($row['UnitText'] ?? ''),
        'rate' => round((float) $row['rate'], 2),
        'amount' => round((float) $row['Amt'], 2),
    ];
}

$hsnSummary = [];
foreach ($hsnRows as $row) {
    $hsnSummary[] = [
        'hsnCode' => trim($row['HsnCode']),
        'taxableVal' => round((float) $row['TaxableVal'], 2),
        'cgstPer' => round((float) $row['CGstRate'], 2),
        'cgstAmt' => round((float) $row['CGstAmt'], 2),
        'sgstPer' => round((float) $row['SGstRate'], 2),
        'sgstAmt' => round((float) $row['SGstAmt'], 2),
        'igstPer' => round((float) $row['IGstRate'], 2),
        'igstAmt' => round((float) $row['IGstAmt'], 2),
    ];
}

$total = (float) $bill['TAmt'];
$disc = (float) $bill['Disc'];
$disc1 = (float) $bill['Disc1'];
$disc2 = (float) $bill['Disc2'];
$disc3 = (float) $bill['Disc3'];
$amountAfterDiscount = $total - $disc - $disc1 - $disc2 - $disc3;

$discounts = [];
if (abs($disc) >= 0.005) {
    $discounts[] = ['label' => trim($bill['DiscMark'] ?? '') ?: 'DISCOUNT', 'percent' => round((float) $bill['DiscPer'], 2), 'amount' => round($disc, 2)];
}
if (abs($disc1) >= 0.005) {
    $discounts[] = ['label' => trim($bill['DiscMark1'] ?? '') ?: 'DISCOUNT', 'percent' => round((float) $bill['DiscPer1'], 2), 'amount' => round($disc1, 2)];
}
if (abs($disc2) >= 0.005) {
    $discounts[] = ['label' => trim($bill['DiscMark2'] ?? '') ?: 'DISCOUNT', 'percent' => round((float) $bill['DiscPer2'], 2), 'amount' => round($disc2, 2)];
}
if (abs($disc3) >= 0.005) {
    $discounts[] = ['label' => trim($bill['DiscMark3'] ?? '') ?: 'DISCOUNT', 'percent' => round((float) $bill['DiscPer3'], 2), 'amount' => round($disc3, 2)];
}

echo json_encode([
    'company' => [
        'name' => trim($company['CompName'] ?? ''),
        'address1' => trim($company['CompAddress1'] ?? ''),
        'address2' => trim($company['CompAddress2'] ?? ''),
        'station' => trim($company['Station'] ?? ''),
        'state' => trim($company['State'] ?? ''),
        'pincode' => trim($company['Pincode'] ?? ''),
        'mobile1' => trim($company['Mobile1'] ?? ''),
        'mobile2' => trim($company['Mobile2'] ?? ''),
        'gstNo' => trim($company['GstNo'] ?? ''),
        'msmeNo' => trim($company['MSMENO'] ?? ''),
        'slogan' => trim($company['Slogan'] ?? ''),
        // CmpData stores these as two free-text fields, not a structured
        // name/account/IFSC split — BankAC is the bank's name/branch
        // line, BankAC1 the account number/IFSC line (verified against
        // several real companies' data — the split itself is consistent,
        // though wording varies firm to firm). Printed as-is, not
        // reassembled into a fixed template.
        'bankName' => trim($company['BankAC'] ?? ''),
        'bankAccountInfo' => trim($company['BankAC1'] ?? ''),
    ],
    'invoice' => [
        'billNo' => trim($bill['PDOCNO'] ?? '') ?: (string) ($bill['BillNo'] ?? ''),
        'billDate' => $bill['BillDate'] !== null ? (new DateTime($bill['BillDate']))->format('Y-m-d') : null,
        'accountName' => trim($bill['AccountName'] ?? ''),
        'address1' => trim($bill['Address1'] ?? ''),
        'address2' => trim($bill['Address2'] ?? ''),
        'gstState' => trim($bill['GSTSTATE'] ?? ''),
        'gstStateId' => $bill['GSTSTATEID'] !== null ? (int) $bill['GSTSTATEID'] : null,
        'orderNo' => trim($bill['OrderNo'] ?? ''),
        'orderDate' => $bill['OrdDated'] !== null ? (new DateTime($bill['OrdDated']))->format('Y-m-d') : null,
        'grNo' => trim($bill['GrNo'] ?? ''),
        'grDate' => $bill['GrDated'] !== null ? (new DateTime($bill['GrDated']))->format('Y-m-d') : null,
        'noOfBundles' => trim($bill['NoOfPkg'] ?? ''),
        'docThrough' => trim($bill['DocThrough'] ?? ''),
    ],
    'items' => $items,
    'hsnSummary' => $hsnSummary,
    'total' => round($total, 2),
    'discounts' => $discounts,
    'amountAfterDiscount' => round($amountAfterDiscount, 2),
    'postage' => round((float) $bill['Postage'], 2),
    'cartage' => round((float) $bill['Cartage'], 2),
    'freight' => round((float) $bill['Freight'], 2),
    'roundOff' => round((float) $bill['ROAmt'], 2),
    'netAmount' => round((float) $bill['NAmt'], 2),
]);
