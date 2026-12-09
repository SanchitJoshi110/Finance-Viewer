/// Everything needed to reproduce the desktop software's own printed
/// Credit Note layout for one SCN — see
/// api_sqlserver/credit_note_print.php.
class CreditNotePrintData {
  final CreditNotePrintCompany company;
  final CreditNotePrintHeader creditNote;
  final List<CreditNotePrintItem> items;
  final List<CreditNotePrintHsnRow> hsnSummary;
  final double total;
  final List<CreditNotePrintDiscount> discounts;
  final double amountAfterDiscount;
  final double postage;
  final double cartage;
  final double freight;
  final double roundOff;
  final double netAmount;

  /// Stored directly on SCNMainInfo's own header row (mWeight/TItemQnty)
  /// — not summed from [items] here, since the desktop's own printed
  /// totals row under the items table reads these same two fields rather
  /// than a live sum. Null when the note has no stored value (mWeight is
  /// blank, or TItemQnty is null).
  final double? totalWeight;
  final double? totalQnty;

  const CreditNotePrintData({
    required this.company,
    required this.creditNote,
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
    this.totalWeight,
    this.totalQnty,
  });

  factory CreditNotePrintData.fromJson(Map<String, dynamic> json) {
    return CreditNotePrintData(
      company: CreditNotePrintCompany.fromJson(json['company'] as Map<String, dynamic>),
      creditNote: CreditNotePrintHeader.fromJson(json['creditNote'] as Map<String, dynamic>),
      items: [
        for (final item in json['items'] as List<dynamic>)
          CreditNotePrintItem.fromJson(item as Map<String, dynamic>),
      ],
      hsnSummary: [
        for (final row in json['hsnSummary'] as List<dynamic>)
          CreditNotePrintHsnRow.fromJson(row as Map<String, dynamic>),
      ],
      total: (json['total'] as num).toDouble(),
      discounts: [
        for (final d in json['discounts'] as List<dynamic>)
          CreditNotePrintDiscount.fromJson(d as Map<String, dynamic>),
      ],
      amountAfterDiscount: (json['amountAfterDiscount'] as num).toDouble(),
      postage: (json['postage'] as num).toDouble(),
      cartage: (json['cartage'] as num).toDouble(),
      freight: (json['freight'] as num).toDouble(),
      roundOff: (json['roundOff'] as num).toDouble(),
      netAmount: (json['netAmount'] as num).toDouble(),
      totalWeight: (json['totalWeight'] as num?)?.toDouble(),
      totalQnty: (json['totalQnty'] as num?)?.toDouble(),
    );
  }
}

/// The firm's own letterhead details (from the fixed 'Company' database's
/// CmpData) — see credit_note_print.php.
class CreditNotePrintCompany {
  final String name;
  final String address1;
  final String address2;
  final String station;
  final String state;
  final String pincode;
  final String email;
  final String phone1;
  final String mobile1;
  final String mobile2;
  final String gstNo;

  /// CmpData stores bank details as two free-text fields rather than a
  /// structured name/account/IFSC split — [bankName] (BankAC) is the
  /// bank's own name/branch line, [bankAccountInfo] (BankAC1) the account
  /// number/IFSC line. Printed as-is, not reassembled into a fixed
  /// template — see credit_note_print.php.
  final String bankName;
  final String bankAccountInfo;

  const CreditNotePrintCompany({
    required this.name,
    required this.address1,
    required this.address2,
    required this.station,
    required this.state,
    required this.pincode,
    required this.email,
    required this.phone1,
    required this.mobile1,
    required this.mobile2,
    required this.gstNo,
    required this.bankName,
    required this.bankAccountInfo,
  });

  factory CreditNotePrintCompany.fromJson(Map<String, dynamic> json) {
    return CreditNotePrintCompany(
      name: json['name'] as String? ?? '',
      address1: json['address1'] as String? ?? '',
      address2: json['address2'] as String? ?? '',
      station: json['station'] as String? ?? '',
      state: json['state'] as String? ?? '',
      pincode: json['pincode'] as String? ?? '',
      email: json['email'] as String? ?? '',
      phone1: json['phone1'] as String? ?? '',
      mobile1: json['mobile1'] as String? ?? '',
      mobile2: json['mobile2'] as String? ?? '',
      gstNo: json['gstNo'] as String? ?? '',
      bankName: json['bankName'] as String? ?? '',
      bankAccountInfo: json['bankAccountInfo'] as String? ?? '',
    );
  }
}

/// This credit note's header fields, from SCNMainInfo (the per-financial-
/// year suffixed table).
class CreditNotePrintHeader {
  final String billNo;
  final DateTime? billDate;
  final String accountName;
  final String address1;
  final String address2;
  final String gstState;
  final int? gstStateId;
  final String againstBillNo;
  final DateTime? againstBillDate;
  final String reason;

  const CreditNotePrintHeader({
    required this.billNo,
    this.billDate,
    required this.accountName,
    required this.address1,
    required this.address2,
    required this.gstState,
    this.gstStateId,
    required this.againstBillNo,
    this.againstBillDate,
    required this.reason,
  });

  factory CreditNotePrintHeader.fromJson(Map<String, dynamic> json) {
    return CreditNotePrintHeader(
      billNo: json['billNo'] as String? ?? '',
      billDate: _parseDate(json['billDate']),
      accountName: json['accountName'] as String? ?? '',
      address1: json['address1'] as String? ?? '',
      address2: json['address2'] as String? ?? '',
      gstState: json['gstState'] as String? ?? '',
      gstStateId: (json['gstStateId'] as num?)?.toInt(),
      againstBillNo: json['againstBillNo'] as String? ?? '',
      againstBillDate: _parseDate(json['againstBillDate']),
      reason: json['reason'] as String? ?? '',
    );
  }

  static DateTime? _parseDate(Object? value) {
    if (value is! String || value.isEmpty) return null;
    return DateTime.tryParse(value);
  }
}

class CreditNotePrintItem {
  final int srNo;
  final String description;
  final double weight;
  final double qnty;
  final String unit;
  final double rate;
  final String hsnCode;
  final double cgstPer;
  final double cgstAmt;
  final double sgstPer;
  final double sgstAmt;
  final double igstPer;
  final double igstAmt;
  final double taxableValue;

  const CreditNotePrintItem({
    required this.srNo,
    required this.description,
    required this.weight,
    required this.qnty,
    required this.unit,
    required this.rate,
    required this.hsnCode,
    required this.cgstPer,
    required this.cgstAmt,
    required this.sgstPer,
    required this.sgstAmt,
    required this.igstPer,
    required this.igstAmt,
    required this.taxableValue,
  });

  factory CreditNotePrintItem.fromJson(Map<String, dynamic> json) {
    return CreditNotePrintItem(
      srNo: json['srNo'] as int? ?? 0,
      description: json['description'] as String? ?? '',
      weight: (json['weight'] as num).toDouble(),
      qnty: (json['qnty'] as num).toDouble(),
      unit: json['unit'] as String? ?? '',
      rate: (json['rate'] as num).toDouble(),
      hsnCode: json['hsnCode'] as String? ?? '',
      cgstPer: (json['cgstPer'] as num).toDouble(),
      cgstAmt: (json['cgstAmt'] as num).toDouble(),
      sgstPer: (json['sgstPer'] as num).toDouble(),
      sgstAmt: (json['sgstAmt'] as num).toDouble(),
      igstPer: (json['igstPer'] as num).toDouble(),
      igstAmt: (json['igstAmt'] as num).toDouble(),
      taxableValue: (json['taxableValue'] as num).toDouble(),
    );
  }
}

/// One HSN code's GST breakdown row, summed across every line item that
/// shares that code.
class CreditNotePrintHsnRow {
  final String hsnCode;
  final double taxableVal;
  final double cgstPer;
  final double cgstAmt;
  final double sgstPer;
  final double sgstAmt;
  final double igstPer;
  final double igstAmt;

  const CreditNotePrintHsnRow({
    required this.hsnCode,
    required this.taxableVal,
    required this.cgstPer,
    required this.cgstAmt,
    required this.sgstPer,
    required this.sgstAmt,
    required this.igstPer,
    required this.igstAmt,
  });

  factory CreditNotePrintHsnRow.fromJson(Map<String, dynamic> json) {
    return CreditNotePrintHsnRow(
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

/// One active discount slot (SCNMainInfo has 4: an unnumbered one plus
/// Disc1/Disc2/Disc3) — only slots with a non-zero amount are included at
/// all (see credit_note_print.php).
class CreditNotePrintDiscount {
  final String label;
  final double percent;
  final double amount;

  const CreditNotePrintDiscount({required this.label, required this.percent, required this.amount});

  factory CreditNotePrintDiscount.fromJson(Map<String, dynamic> json) {
    return CreditNotePrintDiscount(
      label: json['label'] as String? ?? '',
      percent: (json['percent'] as num).toDouble(),
      amount: (json['amount'] as num).toDouble(),
    );
  }
}
