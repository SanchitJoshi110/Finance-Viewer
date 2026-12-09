/// A ledger account from AccountMaster, for the account selection list.
class AccountSummary {
  final int id;
  final String name;
  final String? altCode;
  final String? gstNo;

  const AccountSummary({
    required this.id,
    required this.name,
    this.altCode,
    this.gstNo,
  });

  String get letter => name.isNotEmpty ? name[0].toUpperCase() : '?';

  String get idLabel {
    final code = altCode;
    if (code != null && code.isNotEmpty) {
      return 'ID: $id | Alt Code: $code';
    }
    return 'ID: $id';
  }
}
