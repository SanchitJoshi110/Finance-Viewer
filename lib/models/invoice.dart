/// One row from the company-wide bill register (BillMainInfo, per-year
/// suffixed, joined with SeriesMaster and AccountMaster) — see
/// api_sqlserver/bills.php.
class Invoice {
  final int billId;
  final String billNo;
  final DateTime date;
  final String partyName;
  final int? accountId;
  final String terms;
  final String series;
  final String station;
  final String address;
  final double amount;

  const Invoice({
    required this.billId,
    required this.billNo,
    required this.date,
    required this.partyName,
    required this.accountId,
    required this.terms,
    required this.series,
    required this.station,
    required this.address,
    required this.amount,
  });
}
