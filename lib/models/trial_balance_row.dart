/// One VoucherDetail entry — never both a debit and a credit on the same
/// row, only one of [debit]/[credit] is ever nonzero, per that entry's own
/// DC flag — see api_sqlserver/trial_balance.php.
class TrialBalanceRow {
  final int accountId;
  final String accountName;
  final String station;
  final double debit;
  final double credit;

  const TrialBalanceRow({
    required this.accountId,
    required this.accountName,
    required this.station,
    required this.debit,
    required this.credit,
  });
}
