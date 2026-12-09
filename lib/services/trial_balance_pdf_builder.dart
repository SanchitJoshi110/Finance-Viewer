import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../models/trial_balance.dart';
import '../utils/indian_number_format.dart';

/// Builds a PDF matching the existing desktop "Trial Balance" printout:
/// letterhead and an Account / Station / Debit / Credit table with a
/// totals row — the multi-account equivalent of StatementPdfBuilder.
class TrialBalancePdfBuilder {
  static const _headerTeal = PdfColor.fromInt(0xFF6FA8A8);
  static const _headerNavy = PdfColor.fromInt(0xFF1F3B57);

  Future<pw.Document> build(
    TrialBalance trialBalance, {
    required String firmName,
    required DateTime periodFrom,
    required DateTime periodTo,
  }) async {
    final doc = pw.Document();

    doc.addPage(
      pw.MultiPage(
        // Trial Balance is company-wide with no row cap, so the account
        // table can genuinely need far more than the package's default
        // 20-page limit per widget — raise it well above anything this
        // report could realistically produce. Without this, the layout
        // engine's internal safety check (an `assert`, so only active in
        // debug/test builds — see pdf's multi_page.dart) throws a
        // TooManyPagesException in debug, and in release builds (where
        // asserts are stripped) it loops forever instead, which is what
        // made the export appear to silently freeze.
        maxPages: 5000,
        margin: const pw.EdgeInsets.fromLTRB(28, 0, 28, 28),
        header: (context) => context.pageNumber == 1 ? _buildLetterhead(firmName) : pw.Container(),
        footer: (context) => pw.Align(
          alignment: pw.Alignment.centerRight,
          child: pw.Text(
            'Page ${context.pageNumber} of ${context.pagesCount}',
            style: const pw.TextStyle(fontSize: 9),
          ),
        ),
        build: (context) => [
          pw.SizedBox(height: 12),
          pw.Center(
            child: pw.Text(
              'Trial Balance',
              style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold, decoration: pw.TextDecoration.underline),
            ),
          ),
          pw.SizedBox(height: 6),
          pw.Text(
            'Period from ${_formatDate(periodFrom)} to ${_formatDate(periodTo)}',
            style: const pw.TextStyle(fontSize: 10),
          ),
          pw.SizedBox(height: 8),
          _buildTableRows(trialBalance),
          _buildTotalsRow(trialBalance),
        ],
      ),
    );

    return doc;
  }

  pw.Widget _buildLetterhead(String firmName) {
    return pw.Container(
      width: double.infinity,
      color: _headerTeal,
      padding: const pw.EdgeInsets.symmetric(vertical: 10),
      margin: const pw.EdgeInsets.only(bottom: 6),
      child: pw.Center(
        child: pw.Text(
          firmName,
          style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold, color: _headerNavy),
        ),
      ),
    );
  }

  /// The account rows themselves, as a [pw.TableHelper.fromTextArray] table
  /// — a `SpanningWidget` the `pdf` package can split across as many pages
  /// as needed. This must stay a top-level item in `MultiPage.build`'s list
  /// (not nested inside a plain `pw.Column` with the totals row) — a
  /// `Column` isn't itself splittable, so once the combined table+totals
  /// block is taller than a single page (routine for a company-wide,
  /// uncapped Trial Balance), `pdf`'s layout can never place it and loops
  /// forever laying out the same page (a `TooManyPagesException` in debug,
  /// an infinite hang in release — this was the "export freezes" bug).
  pw.Widget _buildTableRows(TrialBalance trialBalance) {
    final headers = ['Account', 'Station', 'Debit', 'Credit'];

    final rows = <List<String>>[
      for (final row in trialBalance.rows)
        [row.accountName, row.station, row.debit == 0 ? '' : _amount(row.debit), row.credit == 0 ? '' : _amount(row.credit)],
    ];

    return pw.TableHelper.fromTextArray(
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
      },
      columnWidths: {
        0: const pw.FlexColumnWidth(3.2),
        1: const pw.FlexColumnWidth(2.2),
        2: const pw.FlexColumnWidth(1.8),
        3: const pw.FlexColumnWidth(1.8),
      },
      cellPadding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 3),
    );
  }

  /// Grand-totals row, kept as its own top-level `MultiPage.build` item (see
  /// [_buildTableRows]) so it simply flows onto a new page on its own if the
  /// table above filled whatever page it landed on.
  pw.Widget _buildTotalsRow(TrialBalance trialBalance) {
    return pw.Container(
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
          pw.Expanded(flex: 54, child: pw.SizedBox()),
          pw.Expanded(
            flex: 23,
            child: pw.Text(
              _amount(trialBalance.totalDebit),
              textAlign: pw.TextAlign.right,
              style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
            ),
          ),
          pw.Expanded(
            flex: 23,
            child: pw.Text(
              _amount(trialBalance.totalCredit),
              textAlign: pw.TextAlign.right,
              style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    return '$day/$month/${date.year}';
  }

  /// Formats a number using Indian digit grouping (e.g. 1234567.89 ->
  /// "12,34,567.89"), matching the desktop trial balance printout.
  String _amount(double value) => formatIndianAmount(value);
}
