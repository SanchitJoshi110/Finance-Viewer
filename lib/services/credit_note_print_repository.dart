import '../models/credit_note_print_data.dart';

/// Source of everything needed to reproduce the desktop software's own
/// printed Credit Note layout for one SCN. Lets CreditNotePdfBuilder be
/// tested with a fake implementation instead of making a real SQL Server
/// connection.
abstract class CreditNotePrintRepository {
  Future<CreditNotePrintData> fetchCreditNotePrintData({
    required String financialYearSuffix,
    required String databaseName,
    required int scnoteId,
  });
}
