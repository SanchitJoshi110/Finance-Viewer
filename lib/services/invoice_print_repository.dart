import '../models/invoice_print_data.dart';

/// Source of everything needed to reproduce the desktop software's own
/// printed tax invoice layout for one bill. Lets InvoicePdfBuilder be
/// tested with a fake implementation instead of making a real SQL Server
/// connection.
abstract class InvoicePrintRepository {
  Future<InvoicePrintData> fetchInvoicePrintData({
    required String financialYearSuffix,
    required String databaseName,
    required int billId,
  });
}
