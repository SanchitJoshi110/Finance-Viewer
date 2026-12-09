import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../models/item_stock_ledger.dart';

/// Builds a PDF matching the existing desktop "Stock Statement" printout:
/// letterhead, item details, and a Date / Narration / Receive / Issue /
/// Balance table — the item-ledger equivalent of StatementPdfBuilder.
class ItemStockLedgerPdfBuilder {
  static const _headerTeal = PdfColor.fromInt(0xFF6FA8A8);
  static const _headerNavy = PdfColor.fromInt(0xFF1F3B57);

  Future<pw.Document> build(
    ItemStockLedger ledger, {
    required String itemName,
    required String itemCode,
    required String firmName,
    required DateTime periodFrom,
    required DateTime periodTo,
  }) async {
    final doc = pw.Document();

    doc.addPage(
      pw.MultiPage(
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
          _buildItemDetails(itemName, itemCode),
          pw.SizedBox(height: 10),
          pw.Text(
            'Period from ${_formatDate(periodFrom)} to ${_formatDate(periodTo)}',
            style: const pw.TextStyle(fontSize: 10),
          ),
          pw.SizedBox(height: 8),
          _buildTable(ledger),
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

  pw.Widget _buildItemDetails(String itemName, String itemCode) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Center(
          child: pw.Text(
            'Stock Statement',
            style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold, decoration: pw.TextDecoration.underline),
          ),
        ),
        pw.SizedBox(height: 6),
        pw.Text('Item : $itemName', style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold)),
        if (itemCode.isNotEmpty) pw.Text('Item Code : $itemCode', style: const pw.TextStyle(fontSize: 9)),
      ],
    );
  }

  pw.Widget _buildTable(ItemStockLedger ledger) {
    final headers = ['Date', 'Narration', 'Receive', 'Issue', 'Balance'];

    final rows = <List<String>>[
      [_formatDate(ledger.openingDate), 'Opening Balance', '', '', _balance(ledger.openingBalance)],
      for (final entry in ledger.entries)
        [
          _formatDate(entry.date),
          entry.narration,
          entry.quantity >= 0 ? _quantity(entry.quantity) : '',
          entry.quantity < 0 ? _quantity(entry.quantity) : '',
          _balance(entry.balance),
        ],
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
        4: pw.Alignment.centerRight,
      },
      columnWidths: {
        0: const pw.FlexColumnWidth(1.4),
        1: const pw.FlexColumnWidth(3.4),
        2: const pw.FlexColumnWidth(1.4),
        3: const pw.FlexColumnWidth(1.4),
        4: const pw.FlexColumnWidth(1.6),
      },
      cellPadding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 3),
    );
  }

  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    return '$day/$month/${date.year}';
  }

  /// Unsigned — for a single row's Receive/Issue column.
  String _quantity(double value) {
    return value == value.roundToDouble() ? value.abs().toStringAsFixed(0) : value.abs().toStringAsFixed(2);
  }

  /// Signed — for the Balance column, which can legitimately go negative.
  String _balance(double value) {
    return value == value.roundToDouble() ? value.toStringAsFixed(0) : value.toStringAsFixed(2);
  }
}
