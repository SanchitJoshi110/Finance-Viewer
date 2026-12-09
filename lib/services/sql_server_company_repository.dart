import '../models/company_summary.dart';
import 'company_repository.dart';
import 'sql_server_client.dart';

/// Fetches firms directly from the fixed 'Company' database's CmpData
/// table, alphabetically by name. Read-only: only ever issues SELECT
/// statements via SqlServerClient.
class SqlServerCompanyRepository implements CompanyRepository {
  final _client = SqlServerClient.instance;

  static const _databaseName = 'Company';

  @override
  Future<List<CompanySummary>> fetchCompanies() async {
    final rows = await _client.select(
      _databaseName,
      '''SELECT CompID, CompCode, CompName, GstNo, PanNo
         FROM CmpData
         WHERE CompCode IS NOT NULL AND LTRIM(RTRIM(CompCode)) <> ''
           AND CompName IS NOT NULL AND LTRIM(RTRIM(CompName)) <> ''
         ORDER BY CompName ASC''',
    );

    return [
      for (final row in rows)
        CompanySummary(
          id: (row['CompID'] as num).toInt(),
          code: (row['CompCode'] as String).trim(),
          name: (row['CompName'] as String?)?.trim() ?? '',
          gstNo: (row['GstNo'] as String?)?.trim(),
          panNo: (row['PanNo'] as String?)?.trim(),
        ),
    ];
  }
}
