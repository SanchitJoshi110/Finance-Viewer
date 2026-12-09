import '../models/company_summary.dart';

/// Source of the firm/company list for FirmSelectionScreen. Lets it be
/// tested with a fake implementation instead of a real SQL Server
/// connection. Unlike AccountRepository/FinancialYearRepository, this
/// always targets the fixed 'Company' database — it's how a firm's own
/// database name gets discovered in the first place.
abstract class CompanyRepository {
  Future<List<CompanySummary>> fetchCompanies();
}
