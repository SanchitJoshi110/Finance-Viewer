<?php
// GET /credit_note_print.php?host=...&db=WSML&financial_year_suffix=20232024&scnote_id=1
//
// Everything needed to reproduce the desktop software's own printed
// Credit Note layout: the firm's own letterhead details (from the fixed
// 'Company' database's CmpData, matched by CompCode — same convention as
// invoice_print.php), this credit note's header/summary fields (from
// SCNMainInfo<FY>), its line items (from BillDetailInfo<FY>, filtered by
// SCNOTEID — same table credit_note_detail.php reads, here selecting the
// wider set of GST/weight columns the printed layout needs), and a
// per-HSN-code GST breakdown grouped from those same line items. Every
// figure here is either a stored column or a straightforward SUM/
// subtraction over stored columns — see CreditNotePdfBuilder's own doc
// comment for exactly which is which. Read-only.

require_once __DIR__ . '/config.php';

$financialYearSuffix = $_GET['financial_year_suffix'] ?? '';
$scnoteId = isset($_GET['scnote_id']) ? (int) $_GET['scnote_id'] : 0;

if (!preg_match('/^\d{8}$/', $financialYearSuffix)) {
    send_error(400, 'Invalid financial year suffix: ' . $financialYearSuffix);
}
if ($scnoteId <= 0) {
    send_error(400, 'Invalid or missing scnote_id parameter');
}

$scnMainTable = 'SCNMainInfo' . $financialYearSuffix;
$billDetailTable = 'BillDetailInfo' . $financialYearSuffix;

$host = get_requested_host();
$databaseName = get_requested_database_name();

// The firm's own letterhead details live in the fixed 'Company' database
// (see companies.php), not the firm's own database — a separate
// connection, same host.
$companyConn = get_db_connection($host, 'Company');
$stmt = $companyConn->prepare(
    'SELECT CompName, CompAddress1, CompAddress2, Station, State, Pincode,
            email, Phone1, Mobile1, Mobile2, GstNo, BankAC, BankAC1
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
    "SELECT BillNo, BillDate, AccountName, Address1, Address2,
            GSTSTATE, GSTSTATEID, PBILLNO, PBILLDATE, REASON,
            TAmt, DiscMark, DiscPer, Disc,
            DiscMark1, DiscPer1, Disc1,
            DiscMark2, DiscPer2, Disc2,
            DiscMark3, DiscPer3, Disc3,
            Postage, Cartage, Freight, ROAmt, NAmt,
            mWeight, TItemQnty
     FROM $scnMainTable WHERE SCNOTEID = ?"
);
$stmt->execute([$scnoteId]);
$note = $stmt->fetch(PDO::FETCH_ASSOC);

if (!$note) {
    $conn = null;
    send_error(404, 'Credit note not found');
}

$stmt = $conn->prepare(
    "SELECT d.SrNo, d.Description, d.NWeight, d.Qnty, u.Unit AS UnitText, d.rate,
            d.HsnCode, d.CGstRate, d.CGstAmt, d.SGstRate, d.SGstAmt, d.IGstRate, d.IGstAmt,
            ISNULL(d.AssAmt, d.Amt) AS TaxableValue
     FROM $billDetailTable d
     LEFT JOIN UnitMaster u ON d.UnitID = u.UnitID
     WHERE d.SCNOTEID = ?
     ORDER BY d.SrNo ASC"
);
$stmt->execute([$scnoteId]);
$itemRows = $stmt->fetchAll(PDO::FETCH_ASSOC);

$stmt = $conn->prepare(
    "SELECT HsnCode,
            SUM(ISNULL(AssAmt, Amt)) AS TaxableVal,
            MAX(CGstRate) AS CGstRate, SUM(CGstAmt) AS CGstAmt,
            MAX(SGstRate) AS SGstRate, SUM(SGstAmt) AS SGstAmt,
            MAX(IGstRate) AS IGstRate, SUM(IGstAmt) AS IGstAmt
     FROM $billDetailTable
     WHERE SCNOTEID = ? AND HsnCode IS NOT NULL AND LTRIM(RTRIM(HsnCode)) <> ''
     GROUP BY HsnCode
     ORDER BY HsnCode ASC"
);
$stmt->execute([$scnoteId]);
$hsnRows = $stmt->fetchAll(PDO::FETCH_ASSOC);
$conn = null;

$items = [];
foreach ($itemRows as $row) {
    $items[] = [
        'srNo' => $row['SrNo'] !== null ? (int) $row['SrNo'] : 0,
        'description' => trim($row['Description'] ?? ''),
        'weight' => $row['NWeight'] !== null ? round((float) $row['NWeight'], 3) : 0.0,
        'qnty' => (float) $row['Qnty'],
        'unit' => trim($row['UnitText'] ?? ''),
        'rate' => round((float) $row['rate'], 2),
        'hsnCode' => trim($row['HsnCode'] ?? ''),
        'cgstPer' => round((float) $row['CGstRate'], 2),
        'cgstAmt' => round((float) $row['CGstAmt'], 2),
        'sgstPer' => round((float) $row['SGstRate'], 2),
        'sgstAmt' => round((float) $row['SGstAmt'], 2),
        'igstPer' => round((float) $row['IGstRate'], 2),
        'igstAmt' => round((float) $row['IGstAmt'], 2),
        'taxableValue' => round((float) $row['TaxableValue'], 2),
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

$total = (float) $note['TAmt'];
$disc = (float) $note['Disc'];
$disc1 = (float) $note['Disc1'];
$disc2 = (float) $note['Disc2'];
$disc3 = (float) $note['Disc3'];
$amountAfterDiscount = $total - $disc - $disc1 - $disc2 - $disc3;

$discounts = [];
if (abs($disc) >= 0.005) {
    $discounts[] = ['label' => trim($note['DiscMark'] ?? '') ?: 'DISCOUNT', 'percent' => round((float) $note['DiscPer'], 2), 'amount' => round($disc, 2)];
}
if (abs($disc1) >= 0.005) {
    $discounts[] = ['label' => trim($note['DiscMark1'] ?? '') ?: 'DISCOUNT', 'percent' => round((float) $note['DiscPer1'], 2), 'amount' => round($disc1, 2)];
}
if (abs($disc2) >= 0.005) {
    $discounts[] = ['label' => trim($note['DiscMark2'] ?? '') ?: 'DISCOUNT', 'percent' => round((float) $note['DiscPer2'], 2), 'amount' => round($disc2, 2)];
}
if (abs($disc3) >= 0.005) {
    $discounts[] = ['label' => trim($note['DiscMark3'] ?? '') ?: 'DISCOUNT', 'percent' => round((float) $note['DiscPer3'], 2), 'amount' => round($disc3, 2)];
}

echo json_encode([
    'company' => [
        'name' => trim($company['CompName'] ?? ''),
        'address1' => trim($company['CompAddress1'] ?? ''),
        'address2' => trim($company['CompAddress2'] ?? ''),
        'station' => trim($company['Station'] ?? ''),
        'state' => trim($company['State'] ?? ''),
        'pincode' => trim($company['Pincode'] ?? ''),
        'email' => trim($company['email'] ?? ''),
        'phone1' => trim($company['Phone1'] ?? ''),
        'mobile1' => trim($company['Mobile1'] ?? ''),
        'mobile2' => trim($company['Mobile2'] ?? ''),
        'gstNo' => trim($company['GstNo'] ?? ''),
        // CmpData stores these as two free-text fields, not a structured
        // name/account/IFSC split — BankAC is the bank's name/branch line,
        // BankAC1 the account number/IFSC line (verified against several
        // real companies' data; format varies a little firm to firm, but
        // the split itself is consistent). Printed as-is, not reassembled
        // into a fixed "<hardcoded bank> A/C NO. <x> IFSC CODE:- <hardcoded>"
        // template.
        'bankName' => trim($company['BankAC'] ?? ''),
        'bankAccountInfo' => trim($company['BankAC1'] ?? ''),
    ],
    'creditNote' => [
        'billNo' => (string) ($note['BillNo'] ?? ''),
        'billDate' => $note['BillDate'] !== null ? (new DateTime($note['BillDate']))->format('Y-m-d') : null,
        'accountName' => trim($note['AccountName'] ?? ''),
        'address1' => trim($note['Address1'] ?? ''),
        'address2' => trim($note['Address2'] ?? ''),
        'gstState' => trim($note['GSTSTATE'] ?? ''),
        'gstStateId' => $note['GSTSTATEID'] !== null ? (int) $note['GSTSTATEID'] : null,
        'againstBillNo' => trim($note['PBILLNO'] ?? ''),
        'againstBillDate' => $note['PBILLDATE'] !== null ? (new DateTime($note['PBILLDATE']))->format('Y-m-d') : null,
        'reason' => trim($note['REASON'] ?? ''),
    ],
    'items' => $items,
    'hsnSummary' => $hsnSummary,
    'total' => round($total, 2),
    'discounts' => $discounts,
    'amountAfterDiscount' => round($amountAfterDiscount, 2),
    'postage' => round((float) $note['Postage'], 2),
    'cartage' => round((float) $note['Cartage'], 2),
    'freight' => round((float) $note['Freight'], 2),
    'roundOff' => round((float) $note['ROAmt'], 2),
    'netAmount' => round((float) $note['NAmt'], 2),
    // Stored on the note's own header row (not derived from summing the
    // line items here) — the desktop's own printed totals row under the
    // items table reads these same two fields, not a live sum, so this
    // matches exactly instead of guessing at a possibly different total.
    'totalWeight' => trim($note['mWeight'] ?? '') !== '' ? round((float) $note['mWeight'], 3) : null,
    'totalQnty' => $note['TItemQnty'] !== null ? round((float) $note['TItemQnty'], 2) : null,
]);
