import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../models/account_statement.dart';
import '../utils/indian_number_format.dart';
import '../models/statement_entry.dart';

/// Builds a PDF matching the existing desktop "Account Statement" printout:
/// letterhead, party details, and a Date / Narration / Debit / Credit /
/// Balance table with a totals row.
class StatementPdfBuilder {
  static const _headerTeal = PdfColor.fromInt(0xFF6FA8A8);
  static const _headerNavy = PdfColor.fromInt(0xFF1F3B57);

  Future<pw.Document> build(
    AccountStatement statement, {
    required String firmName,
    required String firmPanNo,
    required String firmGstNo,
  }) async {
    final doc = pw.Document();

    doc.addPage(
      pw.MultiPage(
        margin: const pw.EdgeInsets.fromLTRB(28, 0, 28, 28),
        header: (context) => context.pageNumber == 1
            ? _buildLetterhead(statement, firmName, firmGstNo)
            : pw.Container(),
        footer: (context) => pw.Align(
          alignment: pw.Alignment.centerRight,
          child: pw.Text(
            'Page ${context.pageNumber} of ${context.pagesCount}',
            style: const pw.TextStyle(fontSize: 9),
          ),
        ),
        build: (context) => [
          pw.SizedBox(height: 12),
          _buildPartyDetails(statement, firmPanNo),
          pw.SizedBox(height: 10),
          pw.Text(
            'Period from ${_formatDate(statement.periodFrom)} to ${_formatDate(statement.periodTo)}',
            style: const pw.TextStyle(fontSize: 10),
          ),
          pw.SizedBox(height: 8),
          _buildTable(statement),
        ],
      ),
    );

    return doc;
  }

  pw.Widget _buildLetterhead(AccountStatement statement, String firmName, String firmGstNo) {
    return pw.Container(
      width: double.infinity,
      color: _headerTeal,
      padding: const pw.EdgeInsets.symmetric(vertical: 10),
      margin: const pw.EdgeInsets.only(bottom: 6),
      child: pw.Column(
        children: [
          pw.Text(
            '$firmName - ${statement.station}',
            style: pw.TextStyle(
              fontSize: 16,
              fontWeight: pw.FontWeight.bold,
              color: _headerNavy,
            ),
          ),
          pw.SizedBox(height: 2),
          pw.Text(statement.address, style: const pw.TextStyle(fontSize: 10, color: _headerNavy)),
          pw.SizedBox(height: 2),
          pw.Text(
            '(F.Y.: ${_financialYearLabel(statement.periodFrom, statement.periodTo)}) GST NO.: $firmGstNo',
            style: pw.TextStyle(fontSize: 9, color: _headerNavy, fontWeight: pw.FontWeight.bold),
          ),
        ],
      ),
    );
  }

  pw.Widget _buildPartyDetails(AccountStatement statement, String firmPanNo) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text('PAN : $firmPanNo', style: const pw.TextStyle(fontSize: 9)),
        pw.SizedBox(height: 6),
        pw.Center(
          child: pw.Text(
            'Account Statement',
            style: pw.TextStyle(
              fontSize: 12,
              fontWeight: pw.FontWeight.bold,
              decoration: pw.TextDecoration.underline,
            ),
          ),
        ),
        pw.SizedBox(height: 6),
        pw.Text(
          'A/c of : ${statement.accountHolder}',
          style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold),
        ),
        pw.Text(
          'IFSC : ${statement.ifscCode}   ${statement.bankAccountNumber}',
          style: const pw.TextStyle(fontSize: 9),
        ),
        pw.Text(statement.station, style: const pw.TextStyle(fontSize: 9)),
      ],
    );
  }

  pw.Widget _buildTable(AccountStatement statement) {
    final headers = ['Date', 'Narration', 'Debit', 'Credit', 'Balance'];

    final rows = <List<String>>[
      // statement.entries already starts with an Opening Balance row (see
      // SqlServerStatementRepository), so the table doesn't add its own.
      for (final entry in statement.entries)
        [
          _formatDate(entry.date),
          entry.particulars,
          entry.type == EntryType.debit ? _amount(entry.amount) : '',
          entry.type == EntryType.credit ? _amount(entry.amount) : '',
          '${_amount(entry.runningBalance)} ${entry.runningBalanceType}',
        ],
    ];

    return pw.Column(
      children: [
        pw.TableHelper.fromTextArray(
          headers: headers,
          data: rows,
          border: pw.TableBorder.all(color: PdfColors.grey700, width: 0.5),
          headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9),
          cellStyle: const pw.TextStyle(fontSize: 9),
          headerAlignment: pw.Alignment.centerLeft,
          cellAlignments: {
            0: pw.Alignment.centerLeft,
            1: pw.Alignment.centerLeft,
            2: pw.Alignment.centerRight,
            3: pw.Alignment.centerRight,
            4: pw.Alignment.centerRight,
          },
          columnWidths: {
            0: const pw.FlexColumnWidth(1.4),
            1: const pw.FlexColumnWidth(3.2),
            2: const pw.FlexColumnWidth(1.6),
            3: const pw.FlexColumnWidth(1.6),
            4: const pw.FlexColumnWidth(1.8),
          },
          cellPadding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 3),
        ),
        pw.Container(
          decoration: const pw.BoxDecoration(
            border: pw.Border(
              left: pw.BorderSide(color: PdfColors.grey700, width: 0.5),
              right: pw.BorderSide(color: PdfColors.grey700, width: 0.5),
              bottom: pw.BorderSide(color: PdfColors.grey700, width: 0.5),
            ),
          ),
          padding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 4),
          child: pw.Row(
            children: [
              pw.Expanded(flex: 14, child: pw.SizedBox()),
              pw.Expanded(
                flex: 16,
                child: pw.Text(
                  _amount(statement.totalDebit),
                  textAlign: pw.TextAlign.right,
                  style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
                ),
              ),
              pw.Expanded(
                flex: 16,
                child: pw.Text(
                  _amount(statement.totalCredit),
                  textAlign: pw.TextAlign.right,
                  style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
                ),
              ),
              pw.Expanded(
                flex: 18,
                child: pw.Text(
                  '${_amount(statement.closingBalance)} ${statement.closingBalanceType}',
                  textAlign: pw.TextAlign.right,
                  style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    return '$day/$month/${date.year}';
  }

  /// Formats a number using Indian digit grouping (e.g. 1234567.89 ->
  /// "12,34,567.89"), matching the desktop statement printout.
  String _amount(double value) => formatIndianAmount(value);

  String _financialYearLabel(DateTime from, DateTime to) {
    return '${from.year}-${to.year}';
  }
}
