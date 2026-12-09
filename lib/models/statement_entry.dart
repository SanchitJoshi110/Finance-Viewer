enum EntryType { debit, credit }

class StatementEntry {
  final DateTime date;
  final String particulars;
  final double amount;
  final EntryType type;
  final double runningBalance;
  final String runningBalanceType;

  const StatementEntry({
    required this.date,
    required this.particulars,
    required this.amount,
    required this.type,
    required this.runningBalance,
    required this.runningBalanceType,
  });
}
