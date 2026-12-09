import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../models/invoice_print_data.dart';
import '../utils/indian_number_format.dart';

/// Builds a PDF replicating the desktop software's own printed "TAX
/// INVOICE" layout for one bill — see api_sqlserver/invoice_print.php for
/// where every field comes from.
///
/// The bank name/IFSC block reads two free-text CmpData columns as-is —
/// BankAC (the bank's own name/branch line) and BankAC1 (account number/
/// IFSC line), not a structured split, see invoice_print.php's own doc
/// comment. The three Terms & Conditions lines are fixed text (no
/// per-firm column for them in the schema).
class InvoicePdfBuilder {
  static const _termsAndConditions = [
    '1. All disputes are subject to Jalandhar jurisdiction only.',
    '2. Goods once sold can not be returned.',
    '3. Our responsibity ceases once the goods leave our premises.',
  ];

  static const _borderColor = PdfColors.black;
  static const _border = pw.BorderSide(color: _borderColor, width: 0.6);

  static const _pageFormat = PdfPageFormat.a4;
  static const _pageMargin = pw.EdgeInsets.all(20);
  static final _pageContentHeight = _pageFormat.height - _pageMargin.vertical;

  Future<pw.Document> build(InvoicePrintData data) async {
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
        // Each section is its own top-level item here (not nested inside
        // one big wrapping Container) — a Container/Column isn't a
        // SpanningWidget, so if the *whole* invoice were one atomic block
        // taller than a single page, it could never be placed at all (the
        // same "TooManyPagesException"/infinite-loop-in-release bug
        // TrialBalancePdfBuilder hit — see its own doc comment). Splitting
        // into sections lets the layout engine place each independently.
        // The items table is deliberately NOT wrapped in a Container —
        // pw.Table is a SpanningWidget and can flow across pages with its
        // header row repeating, but only when it's a bare top-level build
        // item; a Container/Column wrapper would block that and force
        // everything onto one page even when it doesn't fit (the earlier
        // bug this replaces). Each section draws its own left/right
        // border (see _boxed, and the items table's own border) so the
        // page still reads as one continuous bordered form.
        build: (context) {
          // The desktop printout always reserves a fixed-height band for
          // line items so a short bill still fills most of a page instead
          // of leaving the totals/footer stranded right under a handful
          // of rows. Reproduced here as a *computed* remaining-space
          // filler (not a constant tuned to any particular bill) — the
          // heights of every other section are estimated from the actual
          // data (address line counts, HSN row count, discount count,
          // etc.), so this adapts to any bill instead of being tuned to
          // one. When a bill has enough items that they alone already
          // fill (or exceed) the remaining space, no filler is added and
          // the table is left free to flow onto a second page — full
          // pagination (repeated header included) is handled natively by
          // pw.Table as a SpanningWidget.
          final fixedSectionsHeight = _estimateFixedSectionsHeight(data);
          final itemsAvailableHeight =
              _pageContentHeight - fixedSectionsHeight - _itemsTableHeaderHeight;
          final itemsRealRowsHeight = data.items.length * _itemsTableRowHeight;
          final itemsFillerHeight = itemsAvailableHeight - itemsRealRowsHeight;

          return [
            _boxed(_buildTopStrip(data), includeTop: true),
            _boxed(_buildCompanyHeader(data.company)),
            _boxed(_buildInvoiceMeta(data.invoice)),
            _boxed(_buildPartyAndShipping(data.invoice)),
            _buildItemsTable(data.items),
            if (itemsFillerHeight > 0)
              _buildItemsFiller(itemsFillerHeight),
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

  double _textLineHeight(double fontSize) => fontSize * 1.2;

  /// Estimated height of every section EXCEPT the items table, used to
  /// work out how much room is left for it on the first page. Mirrors
  /// each `_buildXxx` method's actual content closely enough to size the
  /// items filler reasonably — see the comment on `build:` above.
  double _estimateFixedSectionsHeight(InvoicePrintData data) {
    final company = data.company;
    final invoice = data.invoice;

    // Top strip: two small lines (GST/MSME) vs one 12pt centered line —
    // the row height is driven by the taller side, plus its padding.
    final topStripHeight = 6 + [2 * _textLineHeight(8), _textLineHeight(12)].reduce((a, b) => a > b ? a : b);

    // Company header.
    final addressLine = [
      company.address1,
      company.address2,
      if (company.station.isNotEmpty) '${company.station}${company.pincode.isNotEmpty ? ' - ${company.pincode}' : ''}',
      company.state,
    ].where((s) => s.isNotEmpty).join(', ');
    final mobileLine = [company.mobile1, company.mobile2].where((s) => s.isNotEmpty).join(', ');
    var companyHeaderHeight = 16 + _textLineHeight(20);
    if (addressLine.isNotEmpty) companyHeaderHeight += 3 + _textLineHeight(9);
    if (mobileLine.isNotEmpty) companyHeaderHeight += 2 + _textLineHeight(9);
    if (company.slogan.isNotEmpty) companyHeaderHeight += 4 + 6 + _textLineHeight(8.5);

    // Invoice meta: single row.
    final invoiceMetaHeight = 6 + _textLineHeight(9);

    // Party & shipping — taller of the two columns.
    var partyLeftHeight = 6 + _textLineHeight(10);
    if (invoice.address1.isNotEmpty) partyLeftHeight += _textLineHeight(9);
    if (invoice.address2.isNotEmpty) partyLeftHeight += _textLineHeight(9);
    partyLeftHeight += 6 + _textLineHeight(9);
    final partyRightHeight = 6 + (5 * (_textLineHeight(9) + 2));
    final partyHeight = partyLeftHeight > partyRightHeight ? partyLeftHeight : partyRightHeight;

    // HSN summary.
    var hsnHeight = 0.0;
    if (data.hsnSummary.isNotEmpty) {
      hsnHeight = (6 + _textLineHeight(7.5)) + data.hsnSummary.length * (6 + _textLineHeight(8));
    }

    // Totals — taller of the bank-details column and the figures column.
    var totalsLeftHeight = 6 + _textLineHeight(8);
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

    // Amount in words.
    final amountInWordsHeight = 6 + _textLineHeight(9);

    // Footer: terms & conditions vs signature block, whichever is taller.
    final termsHeight = _textLineHeight(8) + _termsAndConditions.length * _textLineHeight(7.5);
    final signatureHeight = _textLineHeight(9) + 16 + _textLineHeight(8);
    final footerHeight = 18 + (termsHeight > signatureHeight ? termsHeight : signatureHeight) + 8 + _textLineHeight(8);

    return topStripHeight +
        companyHeaderHeight +
        invoiceMetaHeight +
        partyHeight +
        hsnHeight +
        totalsHeight +
        amountInWordsHeight +
        footerHeight;
  }

  pw.Widget _boxed(pw.Widget child, {bool includeBottom = false, bool includeTop = false}) {
    return pw.Container(
      // Without this, each top-level section sizes to its own content's
      // intrinsic width instead of stretching to the full page width —
      // MultiPage doesn't force top-level build-list items to fill the
      // available width the way a single wrapping Container did before
      // (see the doc comment on `build:` above for why that wrapper was
      // removed). This is what made the exported PDF look like it only
      // covered half the page.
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

  pw.Widget _buildTopStrip(InvoicePrintData data) {
    return pw.Table(
      columnWidths: const {0: pw.FlexColumnWidth(3), 1: pw.FlexColumnWidth(4), 2: pw.FlexColumnWidth(3)},
      defaultVerticalAlignment: pw.TableCellVerticalAlignment.middle,
      border: const pw.TableBorder(verticalInside: _border),
      children: [
        pw.TableRow(children: [
          pw.Padding(
            padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 3),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text('GST No. : ${data.company.gstNo}', style: const pw.TextStyle(fontSize: 8)),
                pw.Text('MSME No. : ${data.company.msmeNo}', style: const pw.TextStyle(fontSize: 8)),
              ],
            ),
          ),
          pw.Padding(
            padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 3),
            child: pw.Text(
              'TAX INVOICE',
              textAlign: pw.TextAlign.center,
              style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold),
            ),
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

  pw.Widget _buildCompanyHeader(InvoicePrintCompany company) {
    final addressLine = [
      company.address1,
      company.address2,
      if (company.station.isNotEmpty) '${company.station}${company.pincode.isNotEmpty ? ' - ${company.pincode}' : ''}',
      company.state,
    ].where((s) => s.isNotEmpty).join(', ');

    final mobileLine = [company.mobile1, company.mobile2].where((s) => s.isNotEmpty).join(', ');

    return pw.Container(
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
          if (mobileLine.isNotEmpty) ...[
            pw.SizedBox(height: 2),
            pw.Text('Mobile : $mobileLine', style: const pw.TextStyle(fontSize: 9)),
          ],
          if (company.slogan.isNotEmpty) ...[
            pw.SizedBox(height: 4),
            pw.Container(
              width: double.infinity,
              color: PdfColors.grey300,
              padding: const pw.EdgeInsets.symmetric(vertical: 3),
              child: pw.Text(
                '(${company.slogan})',
                textAlign: pw.TextAlign.center,
                style: pw.TextStyle(fontSize: 8.5, fontWeight: pw.FontWeight.bold),
              ),
            ),
          ],
        ],
      ),
    );
  }

  pw.Widget _buildInvoiceMeta(InvoicePrintHeader invoice) {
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
                pw.TextSpan(text: 'INVOICE NO. : ', style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold)),
                pw.TextSpan(text: invoice.billNo, style: const pw.TextStyle(fontSize: 9)),
              ]),
            ),
          ),
          pw.Padding(
            padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 3),
            child: pw.RichText(
              text: pw.TextSpan(children: [
                pw.TextSpan(text: 'DATED : ', style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold)),
                pw.TextSpan(text: _formatDate(invoice.billDate), style: const pw.TextStyle(fontSize: 9)),
              ]),
            ),
          ),
        ]),
      ],
    );
  }

  pw.Widget _buildPartyAndShipping(InvoicePrintHeader invoice) {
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
                pw.Text(invoice.accountName, style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold)),
                if (invoice.address1.isNotEmpty) pw.Text(invoice.address1, style: const pw.TextStyle(fontSize: 9)),
                if (invoice.address2.isNotEmpty) pw.Text(invoice.address2, style: const pw.TextStyle(fontSize: 9)),
                pw.SizedBox(height: 6),
                pw.Text('State : ${invoice.gstState}   State Code : ${invoice.gstStateId ?? ''}',
                    style: const pw.TextStyle(fontSize: 9)),
              ],
            ),
          ),
          pw.Padding(
            padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 3),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                _metaRow('Order No.', invoice.orderNo, _formatDate(invoice.orderDate)),
                _metaRow('G. R. No.', invoice.grNo, _formatDate(invoice.grDate)),
                pw.Text('No. of Bundles : ${invoice.noOfBundles}', style: const pw.TextStyle(fontSize: 9)),
                pw.Text('Transport : ', style: const pw.TextStyle(fontSize: 9)),
                pw.Text('Doc. through : ${invoice.docThrough}', style: const pw.TextStyle(fontSize: 9)),
              ],
            ),
          ),
        ]),
      ],
    );
  }

  pw.Widget _metaRow(String label, String value, String dateValue) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 2),
      child: pw.Text('$label : $value   Date : $dateValue', style: const pw.TextStyle(fontSize: 9)),
    );
  }

  static const _itemsTableHeaderHeight = 22.0;
  static const _itemsTableRowHeight = 15.5;

  static const _itemColumnWidths = {
    0: pw.FlexColumnWidth(0.6),
    1: pw.FlexColumnWidth(1.0),
    2: pw.FlexColumnWidth(4.5),
    3: pw.FlexColumnWidth(1.1),
    4: pw.FlexColumnWidth(1.3),
    5: pw.FlexColumnWidth(1.3),
    6: pw.FlexColumnWidth(1.5),
  };

  /// Deliberately returned bare (no Container/Column wrapper) so this
  /// stays a genuine SpanningWidget — see the doc comment on `build:` in
  /// [build]. Carries its own left/right/top border directly since it
  /// can't rely on `_boxed`'s wrapper for that without losing pagination.
  pw.Widget _buildItemsTable(List<InvoicePrintItem> items) {
    final headers = ['S.No', 'Code', 'Particulars', 'Weight (Kg)', 'Qty.', 'Rate', 'Amount Rs.'];

    final rows = <List<String>>[
      for (final item in items)
        [
          '${item.srNo}',
          item.code,
          item.description,
          item.weight == 0 ? '' : item.weight.toStringAsFixed(3),
          '${_formatQnty(item.qnty)} ${item.unit}'.trim(),
          _amount(item.rate),
          _amount(item.amount),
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
      headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 8),
      cellStyle: const pw.TextStyle(fontSize: 8.5),
      headerAlignment: pw.Alignment.center,
      cellAlignments: {
        0: pw.Alignment.center,
        1: pw.Alignment.centerLeft,
        2: pw.Alignment.centerLeft,
        3: pw.Alignment.centerRight,
        4: pw.Alignment.center,
        5: pw.Alignment.centerRight,
        6: pw.Alignment.centerRight,
      },
      columnWidths: _itemColumnWidths,
      cellPadding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 2),
    );
  }

  /// Blank continuation of the items table for a short invoice — keeps
  /// the column divider lines running all the way down to the HSN/totals
  /// section instead of stopping partway down the page, matching the
  /// desktop's own printout. Same column widths/left/right border as
  /// [_buildItemsTable] — no horizontal lines, since there's no row data
  /// here.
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

  pw.Widget _buildHsnSummary(List<InvoicePrintHsnRow> hsnSummary) {
    if (hsnSummary.isEmpty) return pw.SizedBox();

    final headers = ['HSN Code', 'Taxable Val.', 'CGST %', 'Amt.', 'SGST %', 'Amt.', 'IGST %', 'Amt.'];
    final rows = <List<String>>[
      for (final row in hsnSummary)
        [
          row.hsnCode,
          _amount(row.taxableVal),
          row.cgstPer == 0 ? '' : row.cgstPer.toStringAsFixed(1),
          row.cgstAmt == 0 ? '' : _amount(row.cgstAmt),
          row.sgstPer == 0 ? '' : row.sgstPer.toStringAsFixed(1),
          row.sgstAmt == 0 ? '' : _amount(row.sgstAmt),
          row.igstPer == 0 ? '' : row.igstPer.toStringAsFixed(1),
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

  pw.Widget _buildTotalsSection(InvoicePrintData data) {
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
                pw.Text('PLEASE DEPOSIT CASH/CHEQUE IN OUR BANK', style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold)),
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
                _totalsRow('${discount.label} @ ${discount.percent.toStringAsFixed(2)}%', -discount.amount),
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
          pw.TextSpan(text: 'AMOUNT IN WORDS : ', style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold)),
          pw.TextSpan(text: _amountInWords(netAmount), style: const pw.TextStyle(fontSize: 9)),
        ]),
      ),
    );
  }

  pw.Widget _buildFooter(InvoicePrintCompany company) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      children: [
        pw.Container(
          decoration: const pw.BoxDecoration(border: pw.Border(top: _border)),
          padding: const pw.EdgeInsets.fromLTRB(6, 8, 6, 10),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Expanded(
                flex: 3,
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text('TERMS & CONDITIONS :', style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold)),
                    for (final line in _termsAndConditions)
                      pw.Text(line, style: const pw.TextStyle(fontSize: 7.5)),
                  ],
                ),
              ),
              pw.Expanded(
                flex: 2,
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    pw.Text('FOR  ${company.name}', style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold)),
                    pw.SizedBox(height: 16),
                    pw.Text('Authorised Signatory', style: const pw.TextStyle(fontSize: 8)),
                  ],
                ),
              ),
            ],
          ),
        ),
        pw.Padding(
          padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 4),
          child: pw.Text('E.&.O.E.', style: const pw.TextStyle(fontSize: 8)),
        ),
      ],
    );
  }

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
  /// (crore/lakh/thousand/hundred), matching the desktop printout's own
  /// wording style. Paise are dropped (the desktop sample rounds to whole
  /// rupees), matching Net Amount already being a rounded figure.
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
