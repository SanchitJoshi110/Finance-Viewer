import 'trial_balance_row.dart';

/// Company-wide trial balance for a period — every voucher entry across
/// every account, plus grand totals (each involved account's opening
/// balance folded in once) — see api_sqlserver/trial_balance.php.
class TrialBalance {
  final List<TrialBalanceRow> rows;
  final double totalDebit;
  final double totalCredit;

  const TrialBalance({
    required this.rows,
    required this.totalDebit,
    required this.totalCredit,
  });
}
