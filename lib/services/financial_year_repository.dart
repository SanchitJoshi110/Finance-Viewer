import '../models/financial_year_option.dart';

/// Source of available financial years. Lets LandingScreen be tested with
/// a fake implementation instead of a real SQL Server connection.
abstract class FinancialYearRepository {
  /// [databaseName] is the selected firm's database (its CompCode from
  /// CmpData, chosen on FirmSelectionScreen) — fYear lives in that
  /// per-company database, not a shared one.
  Future<List<FinancialYearOption>> fetchFinancialYears(String databaseName);
}
