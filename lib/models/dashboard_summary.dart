/// Company-wide aggregates for the Home dashboard — see
/// api_sqlserver/dashboard_summary.php for exactly how each figure is
/// computed (both are real aggregate queries, not placeholders).
class DashboardSummary {
  final double netReceivableBalance;
  final String netReceivableBalanceType;
  final int itemsUnderReorderCount;

  const DashboardSummary({
    required this.netReceivableBalance,
    required this.netReceivableBalanceType,
    required this.itemsUnderReorderCount,
  });

  factory DashboardSummary.fromJson(Map<String, dynamic> json) {
    return DashboardSummary(
      netReceivableBalance: (json['netReceivableBalance'] as num).toDouble(),
      netReceivableBalanceType: json['netReceivableBalanceType'] as String? ?? 'DR',
      itemsUnderReorderCount: json['itemsUnderReorderCount'] as int? ?? 0,
    );
  }
}
