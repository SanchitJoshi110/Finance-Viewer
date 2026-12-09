import '../models/dashboard_summary.dart';

/// Source of the Home dashboard's company-wide aggregates. Lets
/// MainMenuScreen be tested with a fake implementation instead of making
/// a real SQL Server connection.
abstract class DashboardSummaryRepository {
  Future<DashboardSummary> fetchDashboardSummary({
    required String financialYearSuffix,
    required String databaseName,
    required DateTime financialYearStart,
    required DateTime asOf,
    int? agentAccountId,
  });
}
