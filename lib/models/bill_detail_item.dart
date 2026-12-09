/// One line item of a bill — BillDetailInfo, per-year suffixed, joined
/// with UnitMaster for the unit's display text — see
/// api_sqlserver/bill_detail.php.
class BillDetailItem {
  final int srNo;
  final String description;
  final String hsnCode;
  final double qnty;
  final String unit;
  final double basicRate;
  final double discPer1;
  final double rate;
  final double gstPer;
  final double discPer2;
  final double amount;

  const BillDetailItem({
    required this.srNo,
    required this.description,
    required this.hsnCode,
    required this.qnty,
    required this.unit,
    required this.basicRate,
    required this.discPer1,
    required this.rate,
    required this.gstPer,
    required this.discPer2,
    required this.amount,
  });
}
