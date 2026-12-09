import '../models/financial_year_option.dart';
import 'financial_year_repository.dart';
import 'sql_server_client.dart';

/// Fetches financial years directly from the SQL Server `fYear` table.
/// Read-only: only ever issues a SELECT via SqlServerClient.
class SqlServerFinancialYearRepository implements FinancialYearRepository {
  final _client = SqlServerClient.instance;

  @override
  Future<List<FinancialYearOption>> fetchFinancialYears(String databaseName) async {
    final rows = await _client.select(
      databaseName,
      'SELECT ID, fYear, dtFrom, dtTo, Def FROM fYear ORDER BY fYear DESC',
    );

    return [
      for (final row in rows)
        FinancialYearOption(
          id: (row['ID'] as num).toInt(),
          label: (row['fYear'] as String?) ?? '',
          dtFrom: _asDateTime(row['dtFrom']),
          dtTo: _asDateTime(row['dtTo']),
          // Def stores the ID of whichever year is current, 0 otherwise.
          isDefault: (row['Def'] as num).toInt() == (row['ID'] as num).toInt(),
        ),
    ];
  }

  DateTime _asDateTime(Object? value) {
    if (value is DateTime) return value;
    return DateTime.parse(value.toString());
  }
}
