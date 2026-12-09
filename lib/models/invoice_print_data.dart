/// Everything needed to reproduce the desktop software's own printed tax
/// invoice layout for one bill — see api_sqlserver/invoice_print.php.
class InvoicePrintData {
  final InvoicePrintCompany company;
  final InvoicePrintHeader invoice;
  final List<InvoicePrintItem> items;
  final List<InvoicePrintHsnRow> hsnSummary;
  final double total;
  final List<InvoicePrintDiscount> discounts;
  final double amountAfterDiscount;
  final double postage;
  final double cartage;
  final double freight;
  final double roundOff;
  final double netAmount;

  const InvoicePrintData({
    required this.company,
    required this.invoice,
    required this.items,
    required this.hsnSummary,
    required this.total,
    required this.discounts,
    required this.amountAfterDiscount,
    required this.postage,
    required this.cartage,
    required this.freight,
    required this.roundOff,
    required this.netAmount,
  });

  factory InvoicePrintData.fromJson(Map<String, dynamic> json) {
    return InvoicePrintData(
      company: InvoicePrintCompany.fromJson(json['company'] as Map<String, dynamic>),
      invoice: InvoicePrintHeader.fromJson(json['invoice'] as Map<String, dynamic>),
      items: [
        for (final item in json['items'] as List<dynamic>)
          InvoicePrintItem.fromJson(item as Map<String, dynamic>),
      ],
      hsnSummary: [
        for (final row in json['hsnSummary'] as List<dynamic>)
          InvoicePrintHsnRow.fromJson(row as Map<String, dynamic>),
      ],
      total: (json['total'] as num).toDouble(),
      discounts: [
        for (final d in json['discounts'] as List<dynamic>)
          InvoicePrintDiscount.fromJson(d as Map<String, dynamic>),
      ],
      amountAfterDiscount: (json['amountAfterDiscount'] as num).toDouble(),
      postage: (json['postage'] as num).toDouble(),
      cartage: (json['cartage'] as num).toDouble(),
      freight: (json['freight'] as num).toDouble(),
      roundOff: (json['roundOff'] as num).toDouble(),
      netAmount: (json['netAmount'] as num).toDouble(),
    );
  }
}

/// The firm's own letterhead details (from the fixed 'Company' database's
/// CmpData) — see invoice_print.php.
class InvoicePrintCompany {
  final String name;
  final String address1;
  final String address2;
  final String station;
  final String state;
  final String pincode;
  final String mobile1;
  final String mobile2;
  final String gstNo;
  final String msmeNo;
  final String slogan;

  /// CmpData stores bank details as two free-text fields rather than a
  /// structured name/account/IFSC split — [bankName] (BankAC) is the
  /// bank's own name/branch line, [bankAccountInfo] (BankAC1) the account
  /// number/IFSC line. Printed as-is, not reassembled into a fixed
  /// template — see invoice_print.php.
  final String bankName;
  final String bankAccountInfo;

  const InvoicePrintCompany({
    required this.name,
    required this.address1,
    required this.address2,
    required this.station,
    required this.state,
    required this.pincode,
    required this.mobile1,
    required this.mobile2,
    required this.gstNo,
    required this.msmeNo,
    required this.slogan,
    required this.bankName,
    required this.bankAccountInfo,
  });

  factory InvoicePrintCompany.fromJson(Map<String, dynamic> json) {
    return InvoicePrintCompany(
      name: json['name'] as String? ?? '',
      address1: json['address1'] as String? ?? '',
      address2: json['address2'] as String? ?? '',
      station: json['station'] as String? ?? '',
      state: json['state'] as String? ?? '',
      pincode: json['pincode'] as String? ?? '',
      mobile1: json['mobile1'] as String? ?? '',
      mobile2: json['mobile2'] as String? ?? '',
      gstNo: json['gstNo'] as String? ?? '',
      msmeNo: json['msmeNo'] as String? ?? '',
      slogan: json['slogan'] as String? ?? '',
      bankName: json['bankName'] as String? ?? '',
      bankAccountInfo: json['bankAccountInfo'] as String? ?? '',
    );
  }
}

/// This bill's header fields, from BillMainInfo (the per-financial-year
/// suffixed table).
class InvoicePrintHeader {
  final String billNo;
  final DateTime? billDate;
  final String accountName;
  final String address1;
  final String address2;
  final String gstState;
  final int? gstStateId;
  final String orderNo;
  final DateTime? orderDate;
  final String grNo;
  final DateTime? grDate;
  final String noOfBundles;

  final String docThrough;

  const InvoicePrintHeader({
    required this.billNo,
    this.billDate,
    required this.accountName,
    required this.address1,
    required this.address2,
    required this.gstState,
    this.gstStateId,
    required this.orderNo,
    this.orderDate,
    required this.grNo,
    this.grDate,
    required this.noOfBundles,
    required this.docThrough,
  });

  factory InvoicePrintHeader.fromJson(Map<String, dynamic> json) {
    return InvoicePrintHeader(
      billNo: json['billNo'] as String? ?? '',
      billDate: _parseDate(json['billDate']),
      accountName: json['accountName'] as String? ?? '',
      address1: json['address1'] as String? ?? '',
      address2: json['address2'] as String? ?? '',
      gstState: json['gstState'] as String? ?? '',
      gstStateId: (json['gstStateId'] as num?)?.toInt(),
      orderNo: json['orderNo'] as String? ?? '',
      orderDate: _parseDate(json['orderDate']),
      grNo: json['grNo'] as String? ?? '',
      grDate: _parseDate(json['grDate']),
      noOfBundles: json['noOfBundles'] as String? ?? '',
      docThrough: json['docThrough'] as String? ?? '',
    );
  }

  static DateTime? _parseDate(Object? value) {
    if (value is! String || value.isEmpty) return null;
    return DateTime.tryParse(value);
  }
}

class InvoicePrintItem {
  final int srNo;
  final String code;
  final String description;
  final double weight;
  final double qnty;
  final String unit;
  final double rate;
  final double amount;

  const InvoicePrintItem({
    required this.srNo,
    required this.code,
    required this.description,
    required this.weight,
    required this.qnty,
    required this.unit,
    required this.rate,
    required this.amount,
  });

  factory InvoicePrintItem.fromJson(Map<String, dynamic> json) {
    return InvoicePrintItem(
      srNo: json['srNo'] as int? ?? 0,
      code: json['code'] as String? ?? '',
      description: json['description'] as String? ?? '',
      weight: (json['weight'] as num).toDouble(),
      qnty: (json['qnty'] as num).toDouble(),
      unit: json['unit'] as String? ?? '',
      rate: (json['rate'] as num).toDouble(),
      amount: (json['amount'] as num).toDouble(),
    );
  }
}

/// One HSN code's GST breakdown row, summed across every line item that
/// shares that code.
class InvoicePrintHsnRow {
  final String hsnCode;
  final double taxableVal;
  final double cgstPer;
  final double cgstAmt;
  final double sgstPer;
  final double sgstAmt;
  final double igstPer;
  final double igstAmt;

  const InvoicePrintHsnRow({
    required this.hsnCode,
    required this.taxableVal,
    required this.cgstPer,
    required this.cgstAmt,
    required this.sgstPer,
    required this.sgstAmt,
    required this.igstPer,
    required this.igstAmt,
  });

  factory InvoicePrintHsnRow.fromJson(Map<String, dynamic> json) {
    return InvoicePrintHsnRow(
      hsnCode: json['hsnCode'] as String? ?? '',
      taxableVal: (json['taxableVal'] as num).toDouble(),
      cgstPer: (json['cgstPer'] as num).toDouble(),
      cgstAmt: (json['cgstAmt'] as num).toDouble(),
      sgstPer: (json['sgstPer'] as num).toDouble(),
      sgstAmt: (json['sgstAmt'] as num).toDouble(),
      igstPer: (json['igstPer'] as num).toDouble(),
      igstAmt: (json['igstAmt'] as num).toDouble(),
    );
  }
}

/// One active discount slot (BillMainInfo has 4: an unnumbered one
/// plus Disc1/Disc2/Disc3) — only slots with a non-zero amount are
/// included at all (see invoice_print.php).
class InvoicePrintDiscount {
  final String label;
  final double percent;
  final double amount;

  const InvoicePrintDiscount({required this.label, required this.percent, required this.amount});

  factory InvoicePrintDiscount.fromJson(Map<String, dynamic> json) {
    return InvoicePrintDiscount(
      label: json['label'] as String? ?? '',
      percent: (json['percent'] as num).toDouble(),
      amount: (json['amount'] as num).toDouble(),
    );
  }
}
