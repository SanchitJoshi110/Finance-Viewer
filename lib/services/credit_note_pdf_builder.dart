import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../models/credit_note_print_data.dart';
import '../utils/indian_number_format.dart';

/// Builds a PDF replicating the desktop software's own printed "CREDIT
/// NOTE" layout for one SCN — see api_sqlserver/credit_note_print.php for
/// where every field comes from, and docs/credit note.pdf for the
/// reference layout this reproduces.
///
/// Every figure here is either a column read straight from the database
/// or a plain arithmetic combination of such columns (a subtraction, or a
/// SUM aggregate) — see credit_note_print.php's own doc comment for
/// exactly which is which, including the bank details (CmpData.BankAC/
/// BankAC1) — nothing in this builder is hardcoded.
///
/// Reuses the same layout techniques already proven on InvoicePdfBuilder
/// (see that class's own doc comments for the bugs each one avoids):
/// every section is an independent top-level `build:` item wrapped in
/// `_boxed` (not one atomic wrapper — avoids TooManyPagesException/an
/// infinite loop if the whole note is taller than one page); the items
/// table is a bare top-level item (not wrapped in a Container/Column) so
/// it stays a genuine SpanningWidget and can flow across pages with its
/// header repeating; every multi-column row uses pw.Table (not
/// pw.Row+pw.Expanded, which gives uneven row heights in this package);
/// no pw.Align/pw.Center in unbounded-height contexts; no
/// CrossAxisAlignment.stretch on a Row. The blank space below a short
/// note's items (so the page still fills out like the desktop's own
/// printout) is a *computed* remaining-space filler — every other
/// section's height is estimated from the real data — not a constant
/// tuned to one note, so a note with enough items to fill the page on
/// its own is left free to flow onto a second page instead of being
/// forced to fit.
class CreditNotePdfBuilder {
  static const _borderColor = PdfColors.black;
  static const _border = pw.BorderSide(color: _borderColor, width: 0.6);

  static const _pageFormat = PdfPageFormat.a4;
  static const _pageMargin = pw.EdgeInsets.all(20);
  static final _pageContentHeight = _pageFormat.height - _pageMargin.vertical;

  static const _itemColumnWidths = {
    0: pw.FlexColumnWidth(0.5),
    1: pw.FlexColumnWidth(3.2),
    2: pw.FlexColumnWidth(1.0),
    3: pw.FlexColumnWidth(1.0),
    4: pw.FlexColumnWidth(1.1),
    5: pw.FlexColumnWidth(0.9),
    6: pw.FlexColumnWidth(0.9),
    7: pw.FlexColumnWidth(0.9),
    8: pw.FlexColumnWidth(1.3),
  };

  Future<pw.Document> build(CreditNotePrintData data) async {
    final doc = pw.Document();

    doc.addPage(
      pw.MultiPage(
        maxPages: 200,
        pageFormat: _pageFormat,
        margin: _pageMargin,
        footer: (context) => pw.Align(
          alignment: pw.Alignment.centerRight,
          child: pw.Text(
            'Page ${context.pageNumber} of ${context.pagesCount}',
            style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700),
          ),
        ),
        build: (context) {
          final fixedSectionsHeight = _estimateFixedSectionsHeight(data);
          final itemsAvailableHeight =
              _pageContentHeight - fixedSectionsHeight - _itemsTableHeaderHeight;
          final itemsRealRowsHeight = data.items.length * _itemsTableRowHeight;
          final itemsFillerHeight = itemsAvailableHeight - itemsRealRowsHeight;

          return [
            _boxed(_buildTopStrip(data), includeTop: true),
            _boxed(_buildCompanyHeader(data.company)),
            _boxed(_buildCreditNoteMeta(data.creditNote)),
            _boxed(_buildPartyAndReference(data.creditNote)),
            _buildItemsTable(data.items),
            if (itemsFillerHeight > 0)
              _buildItemsFiller(itemsFillerHeight),
            _boxed(_buildItemTotalsRow(data)),
            _boxed(_buildHsnSummary(data.hsnSummary)),
            _boxed(_buildTotalsSection(data)),
            _boxed(_buildAmountInWords(data.netAmount)),
            _boxed(_buildFooter(data.company), includeBottom: true),
          ];
        },
      ),
    );

    return doc;
  }

  pw.Widget _boxed(pw.Widget child, {bool includeBottom = false, bool includeTop = false}) {
    return pw.Container(
      width: double.infinity,
      decoration: pw.BoxDecoration(
        border: pw.Border(
          top: includeTop ? _border : pw.BorderSide.none,
          left: _border,
          right: _border,
          bottom: includeBottom ? _border : pw.BorderSide.none,
        ),
      ),
      child: child,
    );
  }

  pw.Widget _cellBox({
    required pw.Widget child,
    pw.EdgeInsets padding = const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 3),
    pw.BoxBorder? border,
  }) {
    return pw.Container(
      padding: padding,
      decoration: pw.BoxDecoration(border: border ?? const pw.Border(top: _border)),
      child: child,
    );
  }

  pw.Widget _buildTopStrip(CreditNotePrintData data) {
    final company = data.company;

    return pw.Table(
      columnWidths: const {0: pw.FlexColumnWidth(1), 1: pw.FlexColumnWidth(1)},
      defaultVerticalAlignment: pw.TableCellVerticalAlignment.middle,
      children: [
        pw.TableRow(children: [
          pw.Padding(
            padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 3),
            child: pw.Text('GSTIN : ${company.gstNo}', style: const pw.TextStyle(fontSize: 8)),
          ),
          pw.Padding(
            padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 3),
            child: pw.Text(
              'Original for Recipient',
              textAlign: pw.TextAlign.right,
              style: const pw.TextStyle(fontSize: 8),
            ),
          ),
        ]),
      ],
    );
  }

  pw.Widget _buildCompanyHeader(CreditNotePrintCompany company) {
    final addressLine = [
      company.address1,
      company.address2,
      if (company.station.isNotEmpty) '${company.station}${company.pincode.isNotEmpty ? '-${company.pincode}' : ''}',
    ].where((s) => s.isNotEmpty).join(', ');

    final mobileLines = [company.mobile1, company.mobile2].where((s) => s.isNotEmpty).toList();

    return pw.Column(
      children: [
        pw.Table(
          columnWidths: const {0: pw.FlexColumnWidth(3), 1: pw.FlexColumnWidth(4), 2: pw.FlexColumnWidth(3)},
          defaultVerticalAlignment: pw.TableCellVerticalAlignment.top,
          border: const pw.TableBorder(top: _border, verticalInside: _border),
          children: [
            pw.TableRow(children: [
              pw.Padding(
                padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                child: pw.Text('Email : ${company.email}', style: const pw.TextStyle(fontSize: 8)),
              ),
              pw.Padding(
                padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                child: pw.Text(
                  'CREDIT NOTE',
                  textAlign: pw.TextAlign.center,
                  style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold),
                ),
              ),
              pw.Padding(
                padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    pw.Text('Phone :- ${company.phone1}', style: const pw.TextStyle(fontSize: 8)),
                    for (final mobile in mobileLines)
                      pw.Text(
                        mobile == mobileLines.first ? 'Mobile :- $mobile' : mobile,
                        style: const pw.TextStyle(fontSize: 8),
                      ),
                  ],
                ),
              ),
            ]),
          ],
        ),
        pw.Container(
          width: double.infinity,
          padding: const pw.EdgeInsets.symmetric(vertical: 8),
          decoration: const pw.BoxDecoration(border: pw.Border(top: _border)),
          child: pw.Column(
            children: [
              pw.Text(
                company.name,
                style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold),
              ),
              if (addressLine.isNotEmpty) ...[
                pw.SizedBox(height: 3),
                pw.Text(addressLine, style: const pw.TextStyle(fontSize: 9)),
              ],
            ],
          ),
        ),
      ],
    );
  }

  pw.Widget _buildCreditNoteMeta(CreditNotePrintHeader creditNote) {
    return pw.Table(
      columnWidths: const {0: pw.FlexColumnWidth(1), 1: pw.FlexColumnWidth(1)},
      defaultVerticalAlignment: pw.TableCellVerticalAlignment.middle,
      border: const pw.TableBorder(top: _border, verticalInside: _border),
      children: [
        pw.TableRow(children: [
          pw.Padding(
            padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 3),
            child: pw.RichText(
              text: pw.TextSpan(children: [
                pw.TextSpan(text: 'Credit Note No. : ', style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold)),
                pw.TextSpan(text: 'SCN-${creditNote.billNo}', style: const pw.TextStyle(fontSize: 9)),
              ]),
            ),
          ),
          pw.Padding(
            padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 3),
            child: pw.RichText(
              text: pw.TextSpan(children: [
                pw.TextSpan(text: 'Dated : ', style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold)),
                pw.TextSpan(text: _formatDate(creditNote.billDate), style: const pw.TextStyle(fontSize: 9)),
              ]),
            ),
          ),
        ]),
      ],
    );
  }

  pw.Widget _buildPartyAndReference(CreditNotePrintHeader creditNote) {
    final pos = creditNote.gstStateId != null
        ? '${creditNote.gstStateId!.toString().padLeft(2, '0')}-${creditNote.gstState}'
        : creditNote.gstState;

    return pw.Table(
      columnWidths: const {0: pw.FlexColumnWidth(3), 1: pw.FlexColumnWidth(2)},
      defaultVerticalAlignment: pw.TableCellVerticalAlignment.top,
      border: const pw.TableBorder(top: _border, verticalInside: _border),
      children: [
        pw.TableRow(children: [
          pw.Padding(
            padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 3),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(creditNote.accountName, style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold)),
                if (creditNote.address1.isNotEmpty) pw.Text(creditNote.address1, style: const pw.TextStyle(fontSize: 9)),
                if (creditNote.address2.isNotEmpty) pw.Text(creditNote.address2, style: const pw.TextStyle(fontSize: 9)),
                pw.SizedBox(height: 6),
                pw.Text('GSTIN :', style: const pw.TextStyle(fontSize: 9)),
                pw.Text('POS : $pos', style: const pw.TextStyle(fontSize: 9)),
              ],
            ),
          ),
          pw.Padding(
            padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 3),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                _metaRow('Against Bill No.', creditNote.againstBillNo),
                _metaRow('Dated', _formatDate(creditNote.againstBillDate)),
                _metaRow('Reason', creditNote.reason),
              ],
            ),
          ),
        ]),
      ],
    );
  }

  pw.Widget _metaRow(String label, String value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 2),
      child: pw.RichText(
        text: pw.TextSpan(children: [
          pw.TextSpan(text: '$label  ', style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold)),
          pw.TextSpan(text: value, style: const pw.TextStyle(fontSize: 9)),
        ]),
      ),
    );
  }

  static const _itemsTableHeaderHeight = 22.0;
  static const _itemsTableRowHeight = 15.5;

  /// Deliberately bare (no Container/Column wrapper) so this stays a
  /// genuine SpanningWidget — see the doc comment on [build].
  pw.Widget _buildItemsTable(List<CreditNotePrintItem> items) {
    final headers = ['S. No.', 'Description of Goods', 'Wgt. (in Kg)', 'Qty.', 'Rate', 'CGST %', 'SGST %', 'IGST %', 'Taxable Value'];

    final rows = <List<String>>[
      for (final item in items)
        [
          '${item.srNo}',
          item.description,
          item.weight == 0 ? '' : item.weight.toStringAsFixed(3),
          '${_formatQnty(item.qnty)} ${item.unit}'.trim(),
          _amount(item.rate),
          item.cgstPer == 0 ? '' : item.cgstPer.toStringAsFixed(2),
          item.sgstPer == 0 ? '' : item.sgstPer.toStringAsFixed(2),
          item.igstPer == 0 ? '' : item.igstPer.toStringAsFixed(2),
          _amount(item.taxableValue),
        ],
    ];

    return pw.TableHelper.fromTextArray(
      headers: headers,
      data: rows,
      border: const pw.TableBorder(
        top: _border,
        left: _border,
        right: _border,
        horizontalInside: pw.BorderSide(color: _borderColor, width: 0.4),
        verticalInside: pw.BorderSide(color: _borderColor, width: 0.4),
      ),
      headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 7.5),
      cellStyle: const pw.TextStyle(fontSize: 8),
      headerAlignment: pw.Alignment.center,
      cellAlignments: {
        0: pw.Alignment.center,
        1: pw.Alignment.centerLeft,
        2: pw.Alignment.centerRight,
        3: pw.Alignment.center,
        4: pw.Alignment.centerRight,
        5: pw.Alignment.centerRight,
        6: pw.Alignment.centerRight,
        7: pw.Alignment.centerRight,
        8: pw.Alignment.centerRight,
      },
      columnWidths: _itemColumnWidths,
      cellPadding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 2),
    );
  }

  /// Blank continuation of the items table for a short note — the
  /// desktop's own printout keeps the column divider lines running all
  /// the way down to the totals row even with no data in between, so a
  /// short note still reads as one continuous grid instead of a table
  /// that stops partway down the page. Same column widths/borders as
  /// [_buildItemsTable] itself (left/right/vertical dividers only — no
  /// horizontal lines, since there's no row data here).
  pw.Widget _buildItemsFiller(double height) {
    return pw.Table(
      columnWidths: _itemColumnWidths,
      border: const pw.TableBorder(left: _border, right: _border, verticalInside: _border),
      children: [
        pw.TableRow(children: [
          for (var i = 0; i < _itemColumnWidths.length; i++) pw.SizedBox(height: height),
        ]),
      ],
    );
  }

  /// Column totals for Weight/Qty at the bottom of the items block (the
  /// desktop printout shows this just above the HSN summary) — read
  /// straight from the note's own stored header fields (mWeight/
  /// TItemQnty), *not* summed from the item rows here: those two don't
  /// always agree (verified against a live note), so summing ourselves
  /// risked showing a number that looks plausible but isn't what the
  /// desktop itself would print.
  pw.Widget _buildItemTotalsRow(CreditNotePrintData data) {
    final totalWeight = data.totalWeight;
    final totalQnty = data.totalQnty;

    return pw.Table(
      columnWidths: _itemColumnWidths,
      border: const pw.TableBorder(top: _border),
      children: [
        pw.TableRow(children: [
          pw.SizedBox(),
          pw.SizedBox(),
          pw.Padding(
            padding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 3),
            child: pw.Text(
              totalWeight == null || totalWeight == 0 ? '' : totalWeight.toStringAsFixed(3),
              textAlign: pw.TextAlign.right,
              style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold),
            ),
          ),
          pw.Padding(
            padding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 3),
            child: pw.Text(
              totalQnty == null ? '' : _formatQnty(totalQnty),
              textAlign: pw.TextAlign.center,
              style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold),
            ),
          ),
          pw.SizedBox(),
          pw.SizedBox(),
          pw.SizedBox(),
          pw.SizedBox(),
          pw.SizedBox(),
        ]),
      ],
    );
  }

  pw.Widget _buildHsnSummary(List<CreditNotePrintHsnRow> hsnSummary) {
    if (hsnSummary.isEmpty) return pw.SizedBox();

    final headers = ['HSN Code', 'Taxable Val.', 'CGST%', 'Amt.', 'SGST%', 'Amt.', 'IGST%', 'Amt.'];
    final rows = <List<String>>[
      for (final row in hsnSummary)
        [
          row.hsnCode,
          _amount(row.taxableVal),
          row.cgstPer == 0 ? '' : row.cgstPer.toStringAsFixed(2),
          row.cgstAmt == 0 ? '' : _amount(row.cgstAmt),
          row.sgstPer == 0 ? '' : row.sgstPer.toStringAsFixed(2),
          row.sgstAmt == 0 ? '' : _amount(row.sgstAmt),
          row.igstPer == 0 ? '' : row.igstPer.toStringAsFixed(2),
          row.igstAmt == 0 ? '' : _amount(row.igstAmt),
        ],
    ];

    return pw.Container(
      decoration: const pw.BoxDecoration(border: pw.Border(top: _border)),
      child: pw.TableHelper.fromTextArray(
        headers: headers,
        data: rows,
        border: pw.TableBorder.symmetric(inside: const pw.BorderSide(color: _borderColor, width: 0.4)),
        headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 7.5),
        cellStyle: const pw.TextStyle(fontSize: 8),
        headerAlignment: pw.Alignment.center,
        cellAlignment: pw.Alignment.centerRight,
        cellAlignments: {0: pw.Alignment.centerLeft},
        cellPadding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 3),
      ),
    );
  }

  pw.Widget _buildTotalsSection(CreditNotePrintData data) {
    return pw.Table(
      columnWidths: const {0: pw.FlexColumnWidth(3), 1: pw.FlexColumnWidth(2)},
      defaultVerticalAlignment: pw.TableCellVerticalAlignment.top,
      border: const pw.TableBorder(top: _border, verticalInside: _border),
      children: [
        pw.TableRow(children: [
          pw.Padding(
            padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 3),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                if (data.company.bankName.isNotEmpty)
                  pw.Text(data.company.bankName, style: const pw.TextStyle(fontSize: 8)),
                if (data.company.bankAccountInfo.isNotEmpty)
                  pw.Text(data.company.bankAccountInfo, style: const pw.TextStyle(fontSize: 8)),
              ],
            ),
          ),
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: [
              _totalsRow('Total', data.total, bold: true),
              for (final discount in data.discounts)
                _totalsRow('@ ${discount.percent.toStringAsFixed(2)}%', discount.amount),
              _totalsRow('Amount', data.amountAfterDiscount, bold: true),
              if (data.postage != 0) _totalsRow('Postage', data.postage),
              if (data.cartage != 0) _totalsRow('Cartage', data.cartage),
              if (data.freight != 0) _totalsRow('Freight', data.freight),
              if (data.roundOff != 0) _totalsRow('Round off Amount', data.roundOff),
              _totalsRow('Net Amount', data.netAmount, bold: true, emphasize: true),
            ],
          ),
        ]),
      ],
    );
  }

  pw.Widget _totalsRow(String label, double value, {bool bold = false, bool emphasize = false}) {
    final style = pw.TextStyle(
      fontSize: emphasize ? 10 : 8.5,
      fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
    );
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(label, style: style),
          pw.Text(_amount(value), style: style),
        ],
      ),
    );
  }

  pw.Widget _buildAmountInWords(double netAmount) {
    return _cellBox(
      child: pw.RichText(
        text: pw.TextSpan(children: [
          pw.TextSpan(text: 'Amt. in Words : ', style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold)),
          pw.TextSpan(text: _amountInWords(netAmount), style: const pw.TextStyle(fontSize: 9)),
        ]),
      ),
    );
  }

  pw.Widget _buildFooter(CreditNotePrintCompany company) {
    return pw.Container(
      decoration: const pw.BoxDecoration(border: pw.Border(top: _border)),
      padding: const pw.EdgeInsets.fromLTRB(6, 8, 6, 10),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.end,
        children: [
          pw.Text('FOR  ${company.name}', style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 16),
          pw.Text('Authorised Signatory', style: const pw.TextStyle(fontSize: 8)),
        ],
      ),
    );
  }

  /// Estimated height of every section EXCEPT the items table, used to
  /// work out how much room is left for it on the first page — mirrors
  /// each `_buildXxx` method's actual content closely enough to size the
  /// items filler reasonably. See InvoicePdfBuilder's identical technique.
  double _estimateFixedSectionsHeight(CreditNotePrintData data) {
    final company = data.company;
    final creditNote = data.creditNote;

    final topStripHeight = 6 + _textLineHeight(8);

    final mobileLineCount = [company.mobile1, company.mobile2].where((s) => s.isNotEmpty).length;
    final companyHeaderRow1Height = 6 + (mobileLineCount + 1) * _textLineHeight(8);

    final addressLine = [
      company.address1,
      company.address2,
      if (company.station.isNotEmpty) company.station,
    ].where((s) => s.isNotEmpty).join(', ');
    var companyHeaderRow2Height = 16 + _textLineHeight(20);
    if (addressLine.isNotEmpty) companyHeaderRow2Height += 3 + _textLineHeight(9);

    final creditNoteMetaHeight = 6 + _textLineHeight(9);

    var partyLeftHeight = 6 + _textLineHeight(10);
    if (creditNote.address1.isNotEmpty) partyLeftHeight += _textLineHeight(9);
    if (creditNote.address2.isNotEmpty) partyLeftHeight += _textLineHeight(9);
    partyLeftHeight += 6 + 2 * _textLineHeight(9);
    final partyRightHeight = 6 + (3 * (_textLineHeight(9) + 2));
    final partyHeight = partyLeftHeight > partyRightHeight ? partyLeftHeight : partyRightHeight;

    const itemTotalsRowHeight = 3 + _itemsTableRowHeight;

    var hsnHeight = 0.0;
    if (data.hsnSummary.isNotEmpty) {
      hsnHeight = (6 + _textLineHeight(7.5)) + data.hsnSummary.length * (6 + _textLineHeight(8));
    }

    var totalsLeftHeight = 6.0;
    if (company.bankName.isNotEmpty) totalsLeftHeight += _textLineHeight(8);
    if (company.bankAccountInfo.isNotEmpty) totalsLeftHeight += _textLineHeight(8);
    final totalsRowCount = 1 /* Total */ +
        data.discounts.length +
        1 /* Amount */ +
        (data.postage != 0 ? 1 : 0) +
        (data.cartage != 0 ? 1 : 0) +
        (data.freight != 0 ? 1 : 0) +
        (data.roundOff != 0 ? 1 : 0);
    final totalsRightHeight = totalsRowCount * (4 + _textLineHeight(8.5)) + (4 + _textLineHeight(10));
    final totalsHeight = totalsLeftHeight > totalsRightHeight ? totalsLeftHeight : totalsRightHeight;

    final amountInWordsHeight = 6 + _textLineHeight(9);

    final footerHeight = 18 + _textLineHeight(9) + 16 + _textLineHeight(8);

    return topStripHeight +
        companyHeaderRow1Height +
        companyHeaderRow2Height +
        creditNoteMetaHeight +
        partyHeight +
        itemTotalsRowHeight +
        hsnHeight +
        totalsHeight +
        amountInWordsHeight +
        footerHeight;
  }

  double _textLineHeight(double fontSize) => fontSize * 1.2;

  String _formatDate(DateTime? date) {
    if (date == null) return '';
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    return '$day/$month/${date.year}';
  }

  String _formatQnty(double qnty) {
    return qnty == qnty.roundToDouble() ? qnty.toStringAsFixed(0) : qnty.toStringAsFixed(2);
  }

  /// Indian digit grouping (e.g. 1234567.89 -> "12,34,567.89"), matching
  /// every other PDF export in this app.
  String _amount(double value) => formatIndianAmount(value);

  static const _ones = [
    '', 'ONE', 'TWO', 'THREE', 'FOUR', 'FIVE', 'SIX', 'SEVEN', 'EIGHT', 'NINE',
    'TEN', 'ELEVEN', 'TWELVE', 'THIRTEEN', 'FOURTEEN', 'FIFTEEN', 'SIXTEEN',
    'SEVENTEEN', 'EIGHTEEN', 'NINETEEN',
  ];
  static const _tens = [
    '', '', 'TWENTY', 'THIRTY', 'FORTY', 'FIFTY', 'SIXTY', 'SEVENTY', 'EIGHTY', 'NINETY',
  ];

  /// "RS. ONE THOUSAND SEVEN HUNDRED EIGHTY FIVE ONLY." — Indian numbering
  /// (crore/lakh/thousand/hundred), matching InvoicePdfBuilder.
  String _amountInWords(double amount) {
    var n = amount.round();
    if (n == 0) return 'RS. ZERO ONLY.';
    final negative = n < 0;
    n = n.abs();

    final parts = <String>[];
    void take(int divisor, String label) {
      if (n >= divisor) {
        parts.add('${_threeDigitsInWords(n ~/ divisor)} $label');
        n %= divisor;
      }
    }

    take(10000000, 'CRORE');
    take(100000, 'LAKH');
    take(1000, 'THOUSAND');
    if (n > 0) parts.add(_threeDigitsInWords(n));

    final words = parts.join(' ').trim();
    return 'RS. ${negative ? 'MINUS ' : ''}$words ONLY.';
  }

  String _threeDigitsInWords(int n) {
    final segments = <String>[];
    if (n >= 100) {
      segments.add('${_ones[n ~/ 100]} HUNDRED');
      n %= 100;
    }
    if (n >= 20) {
      segments.add(_tens[n ~/ 10]);
      if (n % 10 != 0) segments.add(_ones[n % 10]);
    } else if (n > 0) {
      segments.add(_ones[n]);
    }
    return segments.join(' ');
  }
}
