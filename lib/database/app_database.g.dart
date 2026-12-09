// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $CachedCompaniesTable extends CachedCompanies
    with TableInfo<$CachedCompaniesTable, CachedCompany> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CachedCompaniesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _codeMeta = const VerificationMeta('code');
  @override
  late final GeneratedColumn<String> code = GeneratedColumn<String>(
    'code',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _gstNoMeta = const VerificationMeta('gstNo');
  @override
  late final GeneratedColumn<String> gstNo = GeneratedColumn<String>(
    'gst_no',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _panNoMeta = const VerificationMeta('panNo');
  @override
  late final GeneratedColumn<String> panNo = GeneratedColumn<String>(
    'pan_no',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _stationMeta = const VerificationMeta(
    'station',
  );
  @override
  late final GeneratedColumn<String> station = GeneratedColumn<String>(
    'station',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [id, code, name, gstNo, panNo, station];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cached_companies';
  @override
  VerificationContext validateIntegrity(
    Insertable<CachedCompany> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('code')) {
      context.handle(
        _codeMeta,
        code.isAcceptableOrUnknown(data['code']!, _codeMeta),
      );
    } else if (isInserting) {
      context.missing(_codeMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('gst_no')) {
      context.handle(
        _gstNoMeta,
        gstNo.isAcceptableOrUnknown(data['gst_no']!, _gstNoMeta),
      );
    }
    if (data.containsKey('pan_no')) {
      context.handle(
        _panNoMeta,
        panNo.isAcceptableOrUnknown(data['pan_no']!, _panNoMeta),
      );
    }
    if (data.containsKey('station')) {
      context.handle(
        _stationMeta,
        station.isAcceptableOrUnknown(data['station']!, _stationMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CachedCompany map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CachedCompany(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      code: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}code'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      gstNo: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}gst_no'],
      ),
      panNo: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}pan_no'],
      ),
      station: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}station'],
      ),
    );
  }

  @override
  $CachedCompaniesTable createAlias(String alias) {
    return $CachedCompaniesTable(attachedDatabase, alias);
  }
}

class CachedCompany extends DataClass implements Insertable<CachedCompany> {
  final int id;
  final String code;
  final String name;
  final String? gstNo;
  final String? panNo;
  final String? station;
  const CachedCompany({
    required this.id,
    required this.code,
    required this.name,
    this.gstNo,
    this.panNo,
    this.station,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['code'] = Variable<String>(code);
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || gstNo != null) {
      map['gst_no'] = Variable<String>(gstNo);
    }
    if (!nullToAbsent || panNo != null) {
      map['pan_no'] = Variable<String>(panNo);
    }
    if (!nullToAbsent || station != null) {
      map['station'] = Variable<String>(station);
    }
    return map;
  }

  CachedCompaniesCompanion toCompanion(bool nullToAbsent) {
    return CachedCompaniesCompanion(
      id: Value(id),
      code: Value(code),
      name: Value(name),
      gstNo: gstNo == null && nullToAbsent
          ? const Value.absent()
          : Value(gstNo),
      panNo: panNo == null && nullToAbsent
          ? const Value.absent()
          : Value(panNo),
      station: station == null && nullToAbsent
          ? const Value.absent()
          : Value(station),
    );
  }

  factory CachedCompany.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CachedCompany(
      id: serializer.fromJson<int>(json['id']),
      code: serializer.fromJson<String>(json['code']),
      name: serializer.fromJson<String>(json['name']),
      gstNo: serializer.fromJson<String?>(json['gstNo']),
      panNo: serializer.fromJson<String?>(json['panNo']),
      station: serializer.fromJson<String?>(json['station']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'code': serializer.toJson<String>(code),
      'name': serializer.toJson<String>(name),
      'gstNo': serializer.toJson<String?>(gstNo),
      'panNo': serializer.toJson<String?>(panNo),
      'station': serializer.toJson<String?>(station),
    };
  }

  CachedCompany copyWith({
    int? id,
    String? code,
    String? name,
    Value<String?> gstNo = const Value.absent(),
    Value<String?> panNo = const Value.absent(),
    Value<String?> station = const Value.absent(),
  }) => CachedCompany(
    id: id ?? this.id,
    code: code ?? this.code,
    name: name ?? this.name,
    gstNo: gstNo.present ? gstNo.value : this.gstNo,
    panNo: panNo.present ? panNo.value : this.panNo,
    station: station.present ? station.value : this.station,
  );
  CachedCompany copyWithCompanion(CachedCompaniesCompanion data) {
    return CachedCompany(
      id: data.id.present ? data.id.value : this.id,
      code: data.code.present ? data.code.value : this.code,
      name: data.name.present ? data.name.value : this.name,
      gstNo: data.gstNo.present ? data.gstNo.value : this.gstNo,
      panNo: data.panNo.present ? data.panNo.value : this.panNo,
      station: data.station.present ? data.station.value : this.station,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CachedCompany(')
          ..write('id: $id, ')
          ..write('code: $code, ')
          ..write('name: $name, ')
          ..write('gstNo: $gstNo, ')
          ..write('panNo: $panNo, ')
          ..write('station: $station')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, code, name, gstNo, panNo, station);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CachedCompany &&
          other.id == this.id &&
          other.code == this.code &&
          other.name == this.name &&
          other.gstNo == this.gstNo &&
          other.panNo == this.panNo &&
          other.station == this.station);
}

class CachedCompaniesCompanion extends UpdateCompanion<CachedCompany> {
  final Value<int> id;
  final Value<String> code;
  final Value<String> name;
  final Value<String?> gstNo;
  final Value<String?> panNo;
  final Value<String?> station;
  const CachedCompaniesCompanion({
    this.id = const Value.absent(),
    this.code = const Value.absent(),
    this.name = const Value.absent(),
    this.gstNo = const Value.absent(),
    this.panNo = const Value.absent(),
    this.station = const Value.absent(),
  });
  CachedCompaniesCompanion.insert({
    this.id = const Value.absent(),
    required String code,
    required String name,
    this.gstNo = const Value.absent(),
    this.panNo = const Value.absent(),
    this.station = const Value.absent(),
  }) : code = Value(code),
       name = Value(name);
  static Insertable<CachedCompany> custom({
    Expression<int>? id,
    Expression<String>? code,
    Expression<String>? name,
    Expression<String>? gstNo,
    Expression<String>? panNo,
    Expression<String>? station,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (code != null) 'code': code,
      if (name != null) 'name': name,
      if (gstNo != null) 'gst_no': gstNo,
      if (panNo != null) 'pan_no': panNo,
      if (station != null) 'station': station,
    });
  }

  CachedCompaniesCompanion copyWith({
    Value<int>? id,
    Value<String>? code,
    Value<String>? name,
    Value<String?>? gstNo,
    Value<String?>? panNo,
    Value<String?>? station,
  }) {
    return CachedCompaniesCompanion(
      id: id ?? this.id,
      code: code ?? this.code,
      name: name ?? this.name,
      gstNo: gstNo ?? this.gstNo,
      panNo: panNo ?? this.panNo,
      station: station ?? this.station,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (code.present) {
      map['code'] = Variable<String>(code.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (gstNo.present) {
      map['gst_no'] = Variable<String>(gstNo.value);
    }
    if (panNo.present) {
      map['pan_no'] = Variable<String>(panNo.value);
    }
    if (station.present) {
      map['station'] = Variable<String>(station.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CachedCompaniesCompanion(')
          ..write('id: $id, ')
          ..write('code: $code, ')
          ..write('name: $name, ')
          ..write('gstNo: $gstNo, ')
          ..write('panNo: $panNo, ')
          ..write('station: $station')
          ..write(')'))
        .toString();
  }
}

class $CachedFinancialYearsTable extends CachedFinancialYears
    with TableInfo<$CachedFinancialYearsTable, CachedFinancialYear> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CachedFinancialYearsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _companyCodeMeta = const VerificationMeta(
    'companyCode',
  );
  @override
  late final GeneratedColumn<String> companyCode = GeneratedColumn<String>(
    'company_code',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _labelMeta = const VerificationMeta('label');
  @override
  late final GeneratedColumn<String> label = GeneratedColumn<String>(
    'label',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dtFromMeta = const VerificationMeta('dtFrom');
  @override
  late final GeneratedColumn<DateTime> dtFrom = GeneratedColumn<DateTime>(
    'dt_from',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dtToMeta = const VerificationMeta('dtTo');
  @override
  late final GeneratedColumn<DateTime> dtTo = GeneratedColumn<DateTime>(
    'dt_to',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _isDefaultYearMeta = const VerificationMeta(
    'isDefaultYear',
  );
  @override
  late final GeneratedColumn<bool> isDefaultYear = GeneratedColumn<bool>(
    'is_default_year',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_default_year" IN (0, 1))',
    ),
  );
  @override
  List<GeneratedColumn> get $columns => [
    companyCode,
    id,
    label,
    dtFrom,
    dtTo,
    isDefaultYear,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cached_financial_years';
  @override
  VerificationContext validateIntegrity(
    Insertable<CachedFinancialYear> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('company_code')) {
      context.handle(
        _companyCodeMeta,
        companyCode.isAcceptableOrUnknown(
          data['company_code']!,
          _companyCodeMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_companyCodeMeta);
    }
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('label')) {
      context.handle(
        _labelMeta,
        label.isAcceptableOrUnknown(data['label']!, _labelMeta),
      );
    } else if (isInserting) {
      context.missing(_labelMeta);
    }
    if (data.containsKey('dt_from')) {
      context.handle(
        _dtFromMeta,
        dtFrom.isAcceptableOrUnknown(data['dt_from']!, _dtFromMeta),
      );
    } else if (isInserting) {
      context.missing(_dtFromMeta);
    }
    if (data.containsKey('dt_to')) {
      context.handle(
        _dtToMeta,
        dtTo.isAcceptableOrUnknown(data['dt_to']!, _dtToMeta),
      );
    } else if (isInserting) {
      context.missing(_dtToMeta);
    }
    if (data.containsKey('is_default_year')) {
      context.handle(
        _isDefaultYearMeta,
        isDefaultYear.isAcceptableOrUnknown(
          data['is_default_year']!,
          _isDefaultYearMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_isDefaultYearMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {companyCode, id};
  @override
  CachedFinancialYear map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CachedFinancialYear(
      companyCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}company_code'],
      )!,
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      label: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}label'],
      )!,
      dtFrom: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}dt_from'],
      )!,
      dtTo: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}dt_to'],
      )!,
      isDefaultYear: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_default_year'],
      )!,
    );
  }

  @override
  $CachedFinancialYearsTable createAlias(String alias) {
    return $CachedFinancialYearsTable(attachedDatabase, alias);
  }
}

class CachedFinancialYear extends DataClass
    implements Insertable<CachedFinancialYear> {
  final String companyCode;
  final int id;
  final String label;
  final DateTime dtFrom;
  final DateTime dtTo;
  final bool isDefaultYear;
  const CachedFinancialYear({
    required this.companyCode,
    required this.id,
    required this.label,
    required this.dtFrom,
    required this.dtTo,
    required this.isDefaultYear,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['company_code'] = Variable<String>(companyCode);
    map['id'] = Variable<int>(id);
    map['label'] = Variable<String>(label);
    map['dt_from'] = Variable<DateTime>(dtFrom);
    map['dt_to'] = Variable<DateTime>(dtTo);
    map['is_default_year'] = Variable<bool>(isDefaultYear);
    return map;
  }

  CachedFinancialYearsCompanion toCompanion(bool nullToAbsent) {
    return CachedFinancialYearsCompanion(
      companyCode: Value(companyCode),
      id: Value(id),
      label: Value(label),
      dtFrom: Value(dtFrom),
      dtTo: Value(dtTo),
      isDefaultYear: Value(isDefaultYear),
    );
  }

  factory CachedFinancialYear.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CachedFinancialYear(
      companyCode: serializer.fromJson<String>(json['companyCode']),
      id: serializer.fromJson<int>(json['id']),
      label: serializer.fromJson<String>(json['label']),
      dtFrom: serializer.fromJson<DateTime>(json['dtFrom']),
      dtTo: serializer.fromJson<DateTime>(json['dtTo']),
      isDefaultYear: serializer.fromJson<bool>(json['isDefaultYear']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'companyCode': serializer.toJson<String>(companyCode),
      'id': serializer.toJson<int>(id),
      'label': serializer.toJson<String>(label),
      'dtFrom': serializer.toJson<DateTime>(dtFrom),
      'dtTo': serializer.toJson<DateTime>(dtTo),
      'isDefaultYear': serializer.toJson<bool>(isDefaultYear),
    };
  }

  CachedFinancialYear copyWith({
    String? companyCode,
    int? id,
    String? label,
    DateTime? dtFrom,
    DateTime? dtTo,
    bool? isDefaultYear,
  }) => CachedFinancialYear(
    companyCode: companyCode ?? this.companyCode,
    id: id ?? this.id,
    label: label ?? this.label,
    dtFrom: dtFrom ?? this.dtFrom,
    dtTo: dtTo ?? this.dtTo,
    isDefaultYear: isDefaultYear ?? this.isDefaultYear,
  );
  CachedFinancialYear copyWithCompanion(CachedFinancialYearsCompanion data) {
    return CachedFinancialYear(
      companyCode: data.companyCode.present
          ? data.companyCode.value
          : this.companyCode,
      id: data.id.present ? data.id.value : this.id,
      label: data.label.present ? data.label.value : this.label,
      dtFrom: data.dtFrom.present ? data.dtFrom.value : this.dtFrom,
      dtTo: data.dtTo.present ? data.dtTo.value : this.dtTo,
      isDefaultYear: data.isDefaultYear.present
          ? data.isDefaultYear.value
          : this.isDefaultYear,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CachedFinancialYear(')
          ..write('companyCode: $companyCode, ')
          ..write('id: $id, ')
          ..write('label: $label, ')
          ..write('dtFrom: $dtFrom, ')
          ..write('dtTo: $dtTo, ')
          ..write('isDefaultYear: $isDefaultYear')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(companyCode, id, label, dtFrom, dtTo, isDefaultYear);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CachedFinancialYear &&
          other.companyCode == this.companyCode &&
          other.id == this.id &&
          other.label == this.label &&
          other.dtFrom == this.dtFrom &&
          other.dtTo == this.dtTo &&
          other.isDefaultYear == this.isDefaultYear);
}

class CachedFinancialYearsCompanion
    extends UpdateCompanion<CachedFinancialYear> {
  final Value<String> companyCode;
  final Value<int> id;
  final Value<String> label;
  final Value<DateTime> dtFrom;
  final Value<DateTime> dtTo;
  final Value<bool> isDefaultYear;
  final Value<int> rowid;
  const CachedFinancialYearsCompanion({
    this.companyCode = const Value.absent(),
    this.id = const Value.absent(),
    this.label = const Value.absent(),
    this.dtFrom = const Value.absent(),
    this.dtTo = const Value.absent(),
    this.isDefaultYear = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CachedFinancialYearsCompanion.insert({
    required String companyCode,
    required int id,
    required String label,
    required DateTime dtFrom,
    required DateTime dtTo,
    required bool isDefaultYear,
    this.rowid = const Value.absent(),
  }) : companyCode = Value(companyCode),
       id = Value(id),
       label = Value(label),
       dtFrom = Value(dtFrom),
       dtTo = Value(dtTo),
       isDefaultYear = Value(isDefaultYear);
  static Insertable<CachedFinancialYear> custom({
    Expression<String>? companyCode,
    Expression<int>? id,
    Expression<String>? label,
    Expression<DateTime>? dtFrom,
    Expression<DateTime>? dtTo,
    Expression<bool>? isDefaultYear,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (companyCode != null) 'company_code': companyCode,
      if (id != null) 'id': id,
      if (label != null) 'label': label,
      if (dtFrom != null) 'dt_from': dtFrom,
      if (dtTo != null) 'dt_to': dtTo,
      if (isDefaultYear != null) 'is_default_year': isDefaultYear,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CachedFinancialYearsCompanion copyWith({
    Value<String>? companyCode,
    Value<int>? id,
    Value<String>? label,
    Value<DateTime>? dtFrom,
    Value<DateTime>? dtTo,
    Value<bool>? isDefaultYear,
    Value<int>? rowid,
  }) {
    return CachedFinancialYearsCompanion(
      companyCode: companyCode ?? this.companyCode,
      id: id ?? this.id,
      label: label ?? this.label,
      dtFrom: dtFrom ?? this.dtFrom,
      dtTo: dtTo ?? this.dtTo,
      isDefaultYear: isDefaultYear ?? this.isDefaultYear,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (companyCode.present) {
      map['company_code'] = Variable<String>(companyCode.value);
    }
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (label.present) {
      map['label'] = Variable<String>(label.value);
    }
    if (dtFrom.present) {
      map['dt_from'] = Variable<DateTime>(dtFrom.value);
    }
    if (dtTo.present) {
      map['dt_to'] = Variable<DateTime>(dtTo.value);
    }
    if (isDefaultYear.present) {
      map['is_default_year'] = Variable<bool>(isDefaultYear.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CachedFinancialYearsCompanion(')
          ..write('companyCode: $companyCode, ')
          ..write('id: $id, ')
          ..write('label: $label, ')
          ..write('dtFrom: $dtFrom, ')
          ..write('dtTo: $dtTo, ')
          ..write('isDefaultYear: $isDefaultYear, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CachedAccountsTable extends CachedAccounts
    with TableInfo<$CachedAccountsTable, CachedAccount> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CachedAccountsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _companyCodeMeta = const VerificationMeta(
    'companyCode',
  );
  @override
  late final GeneratedColumn<String> companyCode = GeneratedColumn<String>(
    'company_code',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _altCodeMeta = const VerificationMeta(
    'altCode',
  );
  @override
  late final GeneratedColumn<String> altCode = GeneratedColumn<String>(
    'alt_code',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _gstNoMeta = const VerificationMeta('gstNo');
  @override
  late final GeneratedColumn<String> gstNo = GeneratedColumn<String>(
    'gst_no',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [companyCode, id, name, altCode, gstNo];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cached_accounts';
  @override
  VerificationContext validateIntegrity(
    Insertable<CachedAccount> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('company_code')) {
      context.handle(
        _companyCodeMeta,
        companyCode.isAcceptableOrUnknown(
          data['company_code']!,
          _companyCodeMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_companyCodeMeta);
    }
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('alt_code')) {
      context.handle(
        _altCodeMeta,
        altCode.isAcceptableOrUnknown(data['alt_code']!, _altCodeMeta),
      );
    }
    if (data.containsKey('gst_no')) {
      context.handle(
        _gstNoMeta,
        gstNo.isAcceptableOrUnknown(data['gst_no']!, _gstNoMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {companyCode, id};
  @override
  CachedAccount map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CachedAccount(
      companyCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}company_code'],
      )!,
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      altCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}alt_code'],
      ),
      gstNo: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}gst_no'],
      ),
    );
  }

  @override
  $CachedAccountsTable createAlias(String alias) {
    return $CachedAccountsTable(attachedDatabase, alias);
  }
}

class CachedAccount extends DataClass implements Insertable<CachedAccount> {
  final String companyCode;
  final int id;
  final String name;
  final String? altCode;
  final String? gstNo;
  const CachedAccount({
    required this.companyCode,
    required this.id,
    required this.name,
    this.altCode,
    this.gstNo,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['company_code'] = Variable<String>(companyCode);
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || altCode != null) {
      map['alt_code'] = Variable<String>(altCode);
    }
    if (!nullToAbsent || gstNo != null) {
      map['gst_no'] = Variable<String>(gstNo);
    }
    return map;
  }

  CachedAccountsCompanion toCompanion(bool nullToAbsent) {
    return CachedAccountsCompanion(
      companyCode: Value(companyCode),
      id: Value(id),
      name: Value(name),
      altCode: altCode == null && nullToAbsent
          ? const Value.absent()
          : Value(altCode),
      gstNo: gstNo == null && nullToAbsent
          ? const Value.absent()
          : Value(gstNo),
    );
  }

  factory CachedAccount.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CachedAccount(
      companyCode: serializer.fromJson<String>(json['companyCode']),
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      altCode: serializer.fromJson<String?>(json['altCode']),
      gstNo: serializer.fromJson<String?>(json['gstNo']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'companyCode': serializer.toJson<String>(companyCode),
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'altCode': serializer.toJson<String?>(altCode),
      'gstNo': serializer.toJson<String?>(gstNo),
    };
  }

  CachedAccount copyWith({
    String? companyCode,
    int? id,
    String? name,
    Value<String?> altCode = const Value.absent(),
    Value<String?> gstNo = const Value.absent(),
  }) => CachedAccount(
    companyCode: companyCode ?? this.companyCode,
    id: id ?? this.id,
    name: name ?? this.name,
    altCode: altCode.present ? altCode.value : this.altCode,
    gstNo: gstNo.present ? gstNo.value : this.gstNo,
  );
  CachedAccount copyWithCompanion(CachedAccountsCompanion data) {
    return CachedAccount(
      companyCode: data.companyCode.present
          ? data.companyCode.value
          : this.companyCode,
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      altCode: data.altCode.present ? data.altCode.value : this.altCode,
      gstNo: data.gstNo.present ? data.gstNo.value : this.gstNo,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CachedAccount(')
          ..write('companyCode: $companyCode, ')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('altCode: $altCode, ')
          ..write('gstNo: $gstNo')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(companyCode, id, name, altCode, gstNo);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CachedAccount &&
          other.companyCode == this.companyCode &&
          other.id == this.id &&
          other.name == this.name &&
          other.altCode == this.altCode &&
          other.gstNo == this.gstNo);
}

class CachedAccountsCompanion extends UpdateCompanion<CachedAccount> {
  final Value<String> companyCode;
  final Value<int> id;
  final Value<String> name;
  final Value<String?> altCode;
  final Value<String?> gstNo;
  final Value<int> rowid;
  const CachedAccountsCompanion({
    this.companyCode = const Value.absent(),
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.altCode = const Value.absent(),
    this.gstNo = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CachedAccountsCompanion.insert({
    required String companyCode,
    required int id,
    required String name,
    this.altCode = const Value.absent(),
    this.gstNo = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : companyCode = Value(companyCode),
       id = Value(id),
       name = Value(name);
  static Insertable<CachedAccount> custom({
    Expression<String>? companyCode,
    Expression<int>? id,
    Expression<String>? name,
    Expression<String>? altCode,
    Expression<String>? gstNo,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (companyCode != null) 'company_code': companyCode,
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (altCode != null) 'alt_code': altCode,
      if (gstNo != null) 'gst_no': gstNo,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CachedAccountsCompanion copyWith({
    Value<String>? companyCode,
    Value<int>? id,
    Value<String>? name,
    Value<String?>? altCode,
    Value<String?>? gstNo,
    Value<int>? rowid,
  }) {
    return CachedAccountsCompanion(
      companyCode: companyCode ?? this.companyCode,
      id: id ?? this.id,
      name: name ?? this.name,
      altCode: altCode ?? this.altCode,
      gstNo: gstNo ?? this.gstNo,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (companyCode.present) {
      map['company_code'] = Variable<String>(companyCode.value);
    }
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (altCode.present) {
      map['alt_code'] = Variable<String>(altCode.value);
    }
    if (gstNo.present) {
      map['gst_no'] = Variable<String>(gstNo.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CachedAccountsCompanion(')
          ..write('companyCode: $companyCode, ')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('altCode: $altCode, ')
          ..write('gstNo: $gstNo, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $CachedCompaniesTable cachedCompanies = $CachedCompaniesTable(
    this,
  );
  late final $CachedFinancialYearsTable cachedFinancialYears =
      $CachedFinancialYearsTable(this);
  late final $CachedAccountsTable cachedAccounts = $CachedAccountsTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    cachedCompanies,
    cachedFinancialYears,
    cachedAccounts,
  ];
}

typedef $$CachedCompaniesTableCreateCompanionBuilder =
    CachedCompaniesCompanion Function({
      Value<int> id,
      required String code,
      required String name,
      Value<String?> gstNo,
      Value<String?> panNo,
      Value<String?> station,
    });
typedef $$CachedCompaniesTableUpdateCompanionBuilder =
    CachedCompaniesCompanion Function({
      Value<int> id,
      Value<String> code,
      Value<String> name,
      Value<String?> gstNo,
      Value<String?> panNo,
      Value<String?> station,
    });

class $$CachedCompaniesTableFilterComposer
    extends Composer<_$AppDatabase, $CachedCompaniesTable> {
  $$CachedCompaniesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get code => $composableBuilder(
    column: $table.code,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get gstNo => $composableBuilder(
    column: $table.gstNo,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get panNo => $composableBuilder(
    column: $table.panNo,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get station => $composableBuilder(
    column: $table.station,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CachedCompaniesTableOrderingComposer
    extends Composer<_$AppDatabase, $CachedCompaniesTable> {
  $$CachedCompaniesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get code => $composableBuilder(
    column: $table.code,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get gstNo => $composableBuilder(
    column: $table.gstNo,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get panNo => $composableBuilder(
    column: $table.panNo,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get station => $composableBuilder(
    column: $table.station,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CachedCompaniesTableAnnotationComposer
    extends Composer<_$AppDatabase, $CachedCompaniesTable> {
  $$CachedCompaniesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get code =>
      $composableBuilder(column: $table.code, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get gstNo =>
      $composableBuilder(column: $table.gstNo, builder: (column) => column);

  GeneratedColumn<String> get panNo =>
      $composableBuilder(column: $table.panNo, builder: (column) => column);

  GeneratedColumn<String> get station =>
      $composableBuilder(column: $table.station, builder: (column) => column);
}

class $$CachedCompaniesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CachedCompaniesTable,
          CachedCompany,
          $$CachedCompaniesTableFilterComposer,
          $$CachedCompaniesTableOrderingComposer,
          $$CachedCompaniesTableAnnotationComposer,
          $$CachedCompaniesTableCreateCompanionBuilder,
          $$CachedCompaniesTableUpdateCompanionBuilder,
          (
            CachedCompany,
            BaseReferences<_$AppDatabase, $CachedCompaniesTable, CachedCompany>,
          ),
          CachedCompany,
          PrefetchHooks Function()
        > {
  $$CachedCompaniesTableTableManager(
    _$AppDatabase db,
    $CachedCompaniesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CachedCompaniesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CachedCompaniesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CachedCompaniesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> code = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String?> gstNo = const Value.absent(),
                Value<String?> panNo = const Value.absent(),
                Value<String?> station = const Value.absent(),
              }) => CachedCompaniesCompanion(
                id: id,
                code: code,
                name: name,
                gstNo: gstNo,
                panNo: panNo,
                station: station,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String code,
                required String name,
                Value<String?> gstNo = const Value.absent(),
                Value<String?> panNo = const Value.absent(),
                Value<String?> station = const Value.absent(),
              }) => CachedCompaniesCompanion.insert(
                id: id,
                code: code,
                name: name,
                gstNo: gstNo,
                panNo: panNo,
                station: station,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CachedCompaniesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CachedCompaniesTable,
      CachedCompany,
      $$CachedCompaniesTableFilterComposer,
      $$CachedCompaniesTableOrderingComposer,
      $$CachedCompaniesTableAnnotationComposer,
      $$CachedCompaniesTableCreateCompanionBuilder,
      $$CachedCompaniesTableUpdateCompanionBuilder,
      (
        CachedCompany,
        BaseReferences<_$AppDatabase, $CachedCompaniesTable, CachedCompany>,
      ),
      CachedCompany,
      PrefetchHooks Function()
    >;
typedef $$CachedFinancialYearsTableCreateCompanionBuilder =
    CachedFinancialYearsCompanion Function({
      required String companyCode,
      required int id,
      required String label,
      required DateTime dtFrom,
      required DateTime dtTo,
      required bool isDefaultYear,
      Value<int> rowid,
    });
typedef $$CachedFinancialYearsTableUpdateCompanionBuilder =
    CachedFinancialYearsCompanion Function({
      Value<String> companyCode,
      Value<int> id,
      Value<String> label,
      Value<DateTime> dtFrom,
      Value<DateTime> dtTo,
      Value<bool> isDefaultYear,
      Value<int> rowid,
    });

class $$CachedFinancialYearsTableFilterComposer
    extends Composer<_$AppDatabase, $CachedFinancialYearsTable> {
  $$CachedFinancialYearsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get companyCode => $composableBuilder(
    column: $table.companyCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get label => $composableBuilder(
    column: $table.label,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get dtFrom => $composableBuilder(
    column: $table.dtFrom,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get dtTo => $composableBuilder(
    column: $table.dtTo,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isDefaultYear => $composableBuilder(
    column: $table.isDefaultYear,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CachedFinancialYearsTableOrderingComposer
    extends Composer<_$AppDatabase, $CachedFinancialYearsTable> {
  $$CachedFinancialYearsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get companyCode => $composableBuilder(
    column: $table.companyCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get label => $composableBuilder(
    column: $table.label,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get dtFrom => $composableBuilder(
    column: $table.dtFrom,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get dtTo => $composableBuilder(
    column: $table.dtTo,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isDefaultYear => $composableBuilder(
    column: $table.isDefaultYear,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CachedFinancialYearsTableAnnotationComposer
    extends Composer<_$AppDatabase, $CachedFinancialYearsTable> {
  $$CachedFinancialYearsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get companyCode => $composableBuilder(
    column: $table.companyCode,
    builder: (column) => column,
  );

  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get label =>
      $composableBuilder(column: $table.label, builder: (column) => column);

  GeneratedColumn<DateTime> get dtFrom =>
      $composableBuilder(column: $table.dtFrom, builder: (column) => column);

  GeneratedColumn<DateTime> get dtTo =>
      $composableBuilder(column: $table.dtTo, builder: (column) => column);

  GeneratedColumn<bool> get isDefaultYear => $composableBuilder(
    column: $table.isDefaultYear,
    builder: (column) => column,
  );
}

class $$CachedFinancialYearsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CachedFinancialYearsTable,
          CachedFinancialYear,
          $$CachedFinancialYearsTableFilterComposer,
          $$CachedFinancialYearsTableOrderingComposer,
          $$CachedFinancialYearsTableAnnotationComposer,
          $$CachedFinancialYearsTableCreateCompanionBuilder,
          $$CachedFinancialYearsTableUpdateCompanionBuilder,
          (
            CachedFinancialYear,
            BaseReferences<
              _$AppDatabase,
              $CachedFinancialYearsTable,
              CachedFinancialYear
            >,
          ),
          CachedFinancialYear,
          PrefetchHooks Function()
        > {
  $$CachedFinancialYearsTableTableManager(
    _$AppDatabase db,
    $CachedFinancialYearsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CachedFinancialYearsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CachedFinancialYearsTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$CachedFinancialYearsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> companyCode = const Value.absent(),
                Value<int> id = const Value.absent(),
                Value<String> label = const Value.absent(),
                Value<DateTime> dtFrom = const Value.absent(),
                Value<DateTime> dtTo = const Value.absent(),
                Value<bool> isDefaultYear = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CachedFinancialYearsCompanion(
                companyCode: companyCode,
                id: id,
                label: label,
                dtFrom: dtFrom,
                dtTo: dtTo,
                isDefaultYear: isDefaultYear,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String companyCode,
                required int id,
                required String label,
                required DateTime dtFrom,
                required DateTime dtTo,
                required bool isDefaultYear,
                Value<int> rowid = const Value.absent(),
              }) => CachedFinancialYearsCompanion.insert(
                companyCode: companyCode,
                id: id,
                label: label,
                dtFrom: dtFrom,
                dtTo: dtTo,
                isDefaultYear: isDefaultYear,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CachedFinancialYearsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CachedFinancialYearsTable,
      CachedFinancialYear,
      $$CachedFinancialYearsTableFilterComposer,
      $$CachedFinancialYearsTableOrderingComposer,
      $$CachedFinancialYearsTableAnnotationComposer,
      $$CachedFinancialYearsTableCreateCompanionBuilder,
      $$CachedFinancialYearsTableUpdateCompanionBuilder,
      (
        CachedFinancialYear,
        BaseReferences<
          _$AppDatabase,
          $CachedFinancialYearsTable,
          CachedFinancialYear
        >,
      ),
      CachedFinancialYear,
      PrefetchHooks Function()
    >;
typedef $$CachedAccountsTableCreateCompanionBuilder =
    CachedAccountsCompanion Function({
      required String companyCode,
      required int id,
      required String name,
      Value<String?> altCode,
      Value<String?> gstNo,
      Value<int> rowid,
    });
typedef $$CachedAccountsTableUpdateCompanionBuilder =
    CachedAccountsCompanion Function({
      Value<String> companyCode,
      Value<int> id,
      Value<String> name,
      Value<String?> altCode,
      Value<String?> gstNo,
      Value<int> rowid,
    });

class $$CachedAccountsTableFilterComposer
    extends Composer<_$AppDatabase, $CachedAccountsTable> {
  $$CachedAccountsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get companyCode => $composableBuilder(
    column: $table.companyCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get altCode => $composableBuilder(
    column: $table.altCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get gstNo => $composableBuilder(
    column: $table.gstNo,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CachedAccountsTableOrderingComposer
    extends Composer<_$AppDatabase, $CachedAccountsTable> {
  $$CachedAccountsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get companyCode => $composableBuilder(
    column: $table.companyCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get altCode => $composableBuilder(
    column: $table.altCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get gstNo => $composableBuilder(
    column: $table.gstNo,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CachedAccountsTableAnnotationComposer
    extends Composer<_$AppDatabase, $CachedAccountsTable> {
  $$CachedAccountsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get companyCode => $composableBuilder(
    column: $table.companyCode,
    builder: (column) => column,
  );

  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get altCode =>
      $composableBuilder(column: $table.altCode, builder: (column) => column);

  GeneratedColumn<String> get gstNo =>
      $composableBuilder(column: $table.gstNo, builder: (column) => column);
}

class $$CachedAccountsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CachedAccountsTable,
          CachedAccount,
          $$CachedAccountsTableFilterComposer,
          $$CachedAccountsTableOrderingComposer,
          $$CachedAccountsTableAnnotationComposer,
          $$CachedAccountsTableCreateCompanionBuilder,
          $$CachedAccountsTableUpdateCompanionBuilder,
          (
            CachedAccount,
            BaseReferences<_$AppDatabase, $CachedAccountsTable, CachedAccount>,
          ),
          CachedAccount,
          PrefetchHooks Function()
        > {
  $$CachedAccountsTableTableManager(
    _$AppDatabase db,
    $CachedAccountsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CachedAccountsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CachedAccountsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CachedAccountsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> companyCode = const Value.absent(),
                Value<int> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String?> altCode = const Value.absent(),
                Value<String?> gstNo = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CachedAccountsCompanion(
                companyCode: companyCode,
                id: id,
                name: name,
                altCode: altCode,
                gstNo: gstNo,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String companyCode,
                required int id,
                required String name,
                Value<String?> altCode = const Value.absent(),
                Value<String?> gstNo = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CachedAccountsCompanion.insert(
                companyCode: companyCode,
                id: id,
                name: name,
                altCode: altCode,
                gstNo: gstNo,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CachedAccountsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CachedAccountsTable,
      CachedAccount,
      $$CachedAccountsTableFilterComposer,
      $$CachedAccountsTableOrderingComposer,
      $$CachedAccountsTableAnnotationComposer,
      $$CachedAccountsTableCreateCompanionBuilder,
      $$CachedAccountsTableUpdateCompanionBuilder,
      (
        CachedAccount,
        BaseReferences<_$AppDatabase, $CachedAccountsTable, CachedAccount>,
      ),
      CachedAccount,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$CachedCompaniesTableTableManager get cachedCompanies =>
      $$CachedCompaniesTableTableManager(_db, _db.cachedCompanies);
  $$CachedFinancialYearsTableTableManager get cachedFinancialYears =>
      $$CachedFinancialYearsTableTableManager(_db, _db.cachedFinancialYears);
  $$CachedAccountsTableTableManager get cachedAccounts =>
      $$CachedAccountsTableTableManager(_db, _db.cachedAccounts);
}
