<?php
// GET /accounts.php
//
// Returns all ledger accounts from AccountMaster, alphabetically by
// name, as a single JSON array. Unlike the Dart-side SqlServerAccountRepository,
// no pagination workaround is needed here — PDO_SQLSRV is Microsoft's
// mature official driver, not the young pure-Dart mssql client that has
// the multi-packet stream bug.
//
// An Agent device (see get_requested_agent_id()) only gets back accounts
// where AgentID matches its own resolved AccountID.

require_once __DIR__ . '/config.php';

$host = get_requested_host();
$databaseName = get_requested_database_name();
$agentId = get_requested_agent_id();
$conn = get_db_connection($host, $databaseName);

if ($agentId !== null) {
    $stmt = $conn->prepare(
        "SELECT AccountID, Ac_Head, AltCode, PartyGstNo
         FROM AccountMaster
         WHERE Ac_Head IS NOT NULL AND LTRIM(RTRIM(Ac_Head)) <> ''
           AND AgentID = ?
         ORDER BY Ac_Head ASC"
    );
    $stmt->execute([$agentId]);
} else {
    $stmt = $conn->query(
        "SELECT AccountID, Ac_Head, AltCode, PartyGstNo
         FROM AccountMaster
         WHERE Ac_Head IS NOT NULL AND LTRIM(RTRIM(Ac_Head)) <> ''
         ORDER BY Ac_Head ASC"
    );
}
$rows = $stmt->fetchAll(PDO::FETCH_ASSOC);
$conn = null;

$accounts = [];
foreach ($rows as $row) {
    $accounts[] = [
        'id' => (int) $row['AccountID'],
        'name' => trim($row['Ac_Head']),
        'altCode' => $row['AltCode'] !== null ? trim($row['AltCode']) : null,
        'gstNo' => $row['PartyGstNo'] !== null ? trim($row['PartyGstNo']) : null,
    ];
}

echo json_encode($accounts);
