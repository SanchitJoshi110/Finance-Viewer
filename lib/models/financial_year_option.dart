/// A financial year row from the `fYear` table (dbo.fYear: CompID, fYear,
/// dtFrom, dtTo, Def, ID). [dtFrom]/[dtTo] are the real period bounds for
/// this year — not assumed from calendar convention.
class FinancialYearOption {
  final int id;
  final String label;
  final DateTime dtFrom;
  final DateTime dtTo;
  final bool isDefault;

  const FinancialYearOption({
    required this.id,
    required this.label,
    required this.dtFrom,
    required this.dtTo,
    required this.isDefault,
  });

  /// 8-digit suffix used in the per-year table names (e.g.
  /// AccountOpeningBalance20262027), derived from the real start/end years.
  String get tableSuffix => '${dtFrom.year}${dtTo.year}';

  // Value equality by id (the fYear.ID primary key): without this, two
  // instances loaded from separate queries (e.g. successive
  // CachedFinancialYearRepository.watchFinancialYears() emissions) never
  // compare equal even when they represent the same year, which broke
  // LandingScreen's selection tick — the selected instance stopped
  // matching the newly-queried list within a frame of being chosen.
  @override
  bool operator ==(Object other) => other is FinancialYearOption && other.id == id;

  @override
  int get hashCode => id.hashCode;
}
