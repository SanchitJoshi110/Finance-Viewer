import 'statement_entry.dart';

class AccountStatement {
  final String accountHolder;
  final String accountSubtitle;
  final DateTime periodFrom;
  final DateTime periodTo;
  final double openingBalance;
  final String openingBalanceType;
  final List<StatementEntry> entries;
  final double totalDebit;
  final double totalCredit;
  final double closingBalance;
  final String closingBalanceType;

  // Letterhead / print details.
  final String address;
  final String station;
  final String ifscCode;
  final String bankAccountNumber;

  const AccountStatement({
    required this.accountHolder,
    required this.accountSubtitle,
    required this.periodFrom,
    required this.periodTo,
    required this.openingBalance,
    required this.openingBalanceType,
    required this.entries,
    required this.totalDebit,
    required this.totalCredit,
    required this.closingBalance,
    required this.closingBalanceType,
    required this.address,
    required this.station,
    required this.ifscCode,
    required this.bankAccountNumber,
  });
}
