/// A firm/company row from the `Company` database's `CmpData` table, shown
/// on FirmSelectionScreen. [code] (CompCode) becomes the database name for
/// everything fetched afterward (financial years, accounts, statements).
class CompanySummary {
  final int id;
  final String code;
  final String name;
  final String? gstNo;
  final String? panNo;
  final String? station;

  const CompanySummary({
    required this.id,
    required this.code,
    required this.name,
    this.gstNo,
    this.panNo,
    this.station,
  });

  // Value equality by id (CompID) — see FinancialYearOption for why this
  // matters once the list is driven by a reactive drift Stream: each
  // emission rebuilds every instance, so selection/comparison can't rely
  // on object identity.
  @override
  bool operator ==(Object other) => other is CompanySummary && other.id == id;

  @override
  int get hashCode => id.hashCode;
}
