// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $AppSettingsTable extends AppSettings
    with TableInfo<$AppSettingsTable, AppSettingsRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AppSettingsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _activeSystemIdMeta = const VerificationMeta(
    'activeSystemId',
  );
  @override
  late final GeneratedColumn<String> activeSystemId = GeneratedColumn<String>(
    'active_system_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<WheelModel, String> wheelModel =
      GeneratedColumn<String>(
        'wheel_model',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: Constant(WheelModel.ryb.name),
      ).withConverter<WheelModel>($AppSettingsTable.$converterwheelModel);
  static const VerificationMeta _hapticsEnabledMeta = const VerificationMeta(
    'hapticsEnabled',
  );
  @override
  late final GeneratedColumn<bool> hapticsEnabled = GeneratedColumn<bool>(
    'haptics_enabled',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("haptics_enabled" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _exportLabelsMeta = const VerificationMeta(
    'exportLabels',
  );
  @override
  late final GeneratedColumn<String> exportLabels = GeneratedColumn<String>(
    'export_labels',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: Constant(encodeExportLabels(defaultExportLabels)),
  );
  @override
  late final GeneratedColumnWithTypeConverter<PdfPageSize, String> pdfPageSize =
      GeneratedColumn<String>(
        'pdf_page_size',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: Constant(defaultPdfPageSize.name),
      ).withConverter<PdfPageSize>($AppSettingsTable.$converterpdfPageSize);
  static const VerificationMeta _walkthroughShownMeta = const VerificationMeta(
    'walkthroughShown',
  );
  @override
  late final GeneratedColumn<bool> walkthroughShown = GeneratedColumn<bool>(
    'walkthrough_shown',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("walkthrough_shown" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _themeIdMeta = const VerificationMeta(
    'themeId',
  );
  @override
  late final GeneratedColumn<String> themeId = GeneratedColumn<String>(
    'theme_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('graphite_dark'),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    activeSystemId,
    wheelModel,
    hapticsEnabled,
    exportLabels,
    pdfPageSize,
    walkthroughShown,
    themeId,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'app_settings';
  @override
  VerificationContext validateIntegrity(
    Insertable<AppSettingsRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('active_system_id')) {
      context.handle(
        _activeSystemIdMeta,
        activeSystemId.isAcceptableOrUnknown(
          data['active_system_id']!,
          _activeSystemIdMeta,
        ),
      );
    }
    if (data.containsKey('haptics_enabled')) {
      context.handle(
        _hapticsEnabledMeta,
        hapticsEnabled.isAcceptableOrUnknown(
          data['haptics_enabled']!,
          _hapticsEnabledMeta,
        ),
      );
    }
    if (data.containsKey('export_labels')) {
      context.handle(
        _exportLabelsMeta,
        exportLabels.isAcceptableOrUnknown(
          data['export_labels']!,
          _exportLabelsMeta,
        ),
      );
    }
    if (data.containsKey('walkthrough_shown')) {
      context.handle(
        _walkthroughShownMeta,
        walkthroughShown.isAcceptableOrUnknown(
          data['walkthrough_shown']!,
          _walkthroughShownMeta,
        ),
      );
    }
    if (data.containsKey('theme_id')) {
      context.handle(
        _themeIdMeta,
        themeId.isAcceptableOrUnknown(data['theme_id']!, _themeIdMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  AppSettingsRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AppSettingsRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      activeSystemId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}active_system_id'],
      ),
      wheelModel: $AppSettingsTable.$converterwheelModel.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}wheel_model'],
        )!,
      ),
      hapticsEnabled: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}haptics_enabled'],
      )!,
      exportLabels: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}export_labels'],
      )!,
      pdfPageSize: $AppSettingsTable.$converterpdfPageSize.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}pdf_page_size'],
        )!,
      ),
      walkthroughShown: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}walkthrough_shown'],
      )!,
      themeId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}theme_id'],
      )!,
    );
  }

  @override
  $AppSettingsTable createAlias(String alias) {
    return $AppSettingsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<WheelModel, String, String> $converterwheelModel =
      const EnumNameConverter<WheelModel>(WheelModel.values);
  static JsonTypeConverter2<PdfPageSize, String, String> $converterpdfPageSize =
      const EnumNameConverter<PdfPageSize>(PdfPageSize.values);
}

class AppSettingsRow extends DataClass implements Insertable<AppSettingsRow> {
  final int id;

  /// The system whose collection is active, or null before onboarding.
  final String? activeSystemId;

  /// The hue wheel the colour wheel and harmonies use. Added in v2.
  final WheelModel wheelModel;

  /// Whether the wheel plays haptic ticks. Added in v3.
  final bool hapticsEnabled;

  /// The labels exported cards and strips show, as stored by
  /// `encodeExportLabels`. Added in v5.
  final String exportLabels;

  /// The paper size of the PDF export. Added in v6.
  final PdfPageSize pdfPageSize;

  /// Whether the walkthrough has opened by itself after onboarding. Added in
  /// v7; rows from earlier versions (already onboarded) are set to true.
  final bool walkthroughShown;

  /// The chosen theme: a registered theme id, or `system` to follow the
  /// phone. Added in v8.
  final String themeId;
  const AppSettingsRow({
    required this.id,
    this.activeSystemId,
    required this.wheelModel,
    required this.hapticsEnabled,
    required this.exportLabels,
    required this.pdfPageSize,
    required this.walkthroughShown,
    required this.themeId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    if (!nullToAbsent || activeSystemId != null) {
      map['active_system_id'] = Variable<String>(activeSystemId);
    }
    {
      map['wheel_model'] = Variable<String>(
        $AppSettingsTable.$converterwheelModel.toSql(wheelModel),
      );
    }
    map['haptics_enabled'] = Variable<bool>(hapticsEnabled);
    map['export_labels'] = Variable<String>(exportLabels);
    {
      map['pdf_page_size'] = Variable<String>(
        $AppSettingsTable.$converterpdfPageSize.toSql(pdfPageSize),
      );
    }
    map['walkthrough_shown'] = Variable<bool>(walkthroughShown);
    map['theme_id'] = Variable<String>(themeId);
    return map;
  }

  AppSettingsCompanion toCompanion(bool nullToAbsent) {
    return AppSettingsCompanion(
      id: Value(id),
      activeSystemId: activeSystemId == null && nullToAbsent
          ? const Value.absent()
          : Value(activeSystemId),
      wheelModel: Value(wheelModel),
      hapticsEnabled: Value(hapticsEnabled),
      exportLabels: Value(exportLabels),
      pdfPageSize: Value(pdfPageSize),
      walkthroughShown: Value(walkthroughShown),
      themeId: Value(themeId),
    );
  }

  factory AppSettingsRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AppSettingsRow(
      id: serializer.fromJson<int>(json['id']),
      activeSystemId: serializer.fromJson<String?>(json['activeSystemId']),
      wheelModel: $AppSettingsTable.$converterwheelModel.fromJson(
        serializer.fromJson<String>(json['wheelModel']),
      ),
      hapticsEnabled: serializer.fromJson<bool>(json['hapticsEnabled']),
      exportLabels: serializer.fromJson<String>(json['exportLabels']),
      pdfPageSize: $AppSettingsTable.$converterpdfPageSize.fromJson(
        serializer.fromJson<String>(json['pdfPageSize']),
      ),
      walkthroughShown: serializer.fromJson<bool>(json['walkthroughShown']),
      themeId: serializer.fromJson<String>(json['themeId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'activeSystemId': serializer.toJson<String?>(activeSystemId),
      'wheelModel': serializer.toJson<String>(
        $AppSettingsTable.$converterwheelModel.toJson(wheelModel),
      ),
      'hapticsEnabled': serializer.toJson<bool>(hapticsEnabled),
      'exportLabels': serializer.toJson<String>(exportLabels),
      'pdfPageSize': serializer.toJson<String>(
        $AppSettingsTable.$converterpdfPageSize.toJson(pdfPageSize),
      ),
      'walkthroughShown': serializer.toJson<bool>(walkthroughShown),
      'themeId': serializer.toJson<String>(themeId),
    };
  }

  AppSettingsRow copyWith({
    int? id,
    Value<String?> activeSystemId = const Value.absent(),
    WheelModel? wheelModel,
    bool? hapticsEnabled,
    String? exportLabels,
    PdfPageSize? pdfPageSize,
    bool? walkthroughShown,
    String? themeId,
  }) => AppSettingsRow(
    id: id ?? this.id,
    activeSystemId: activeSystemId.present
        ? activeSystemId.value
        : this.activeSystemId,
    wheelModel: wheelModel ?? this.wheelModel,
    hapticsEnabled: hapticsEnabled ?? this.hapticsEnabled,
    exportLabels: exportLabels ?? this.exportLabels,
    pdfPageSize: pdfPageSize ?? this.pdfPageSize,
    walkthroughShown: walkthroughShown ?? this.walkthroughShown,
    themeId: themeId ?? this.themeId,
  );
  AppSettingsRow copyWithCompanion(AppSettingsCompanion data) {
    return AppSettingsRow(
      id: data.id.present ? data.id.value : this.id,
      activeSystemId: data.activeSystemId.present
          ? data.activeSystemId.value
          : this.activeSystemId,
      wheelModel: data.wheelModel.present
          ? data.wheelModel.value
          : this.wheelModel,
      hapticsEnabled: data.hapticsEnabled.present
          ? data.hapticsEnabled.value
          : this.hapticsEnabled,
      exportLabels: data.exportLabels.present
          ? data.exportLabels.value
          : this.exportLabels,
      pdfPageSize: data.pdfPageSize.present
          ? data.pdfPageSize.value
          : this.pdfPageSize,
      walkthroughShown: data.walkthroughShown.present
          ? data.walkthroughShown.value
          : this.walkthroughShown,
      themeId: data.themeId.present ? data.themeId.value : this.themeId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AppSettingsRow(')
          ..write('id: $id, ')
          ..write('activeSystemId: $activeSystemId, ')
          ..write('wheelModel: $wheelModel, ')
          ..write('hapticsEnabled: $hapticsEnabled, ')
          ..write('exportLabels: $exportLabels, ')
          ..write('pdfPageSize: $pdfPageSize, ')
          ..write('walkthroughShown: $walkthroughShown, ')
          ..write('themeId: $themeId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    activeSystemId,
    wheelModel,
    hapticsEnabled,
    exportLabels,
    pdfPageSize,
    walkthroughShown,
    themeId,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AppSettingsRow &&
          other.id == this.id &&
          other.activeSystemId == this.activeSystemId &&
          other.wheelModel == this.wheelModel &&
          other.hapticsEnabled == this.hapticsEnabled &&
          other.exportLabels == this.exportLabels &&
          other.pdfPageSize == this.pdfPageSize &&
          other.walkthroughShown == this.walkthroughShown &&
          other.themeId == this.themeId);
}

class AppSettingsCompanion extends UpdateCompanion<AppSettingsRow> {
  final Value<int> id;
  final Value<String?> activeSystemId;
  final Value<WheelModel> wheelModel;
  final Value<bool> hapticsEnabled;
  final Value<String> exportLabels;
  final Value<PdfPageSize> pdfPageSize;
  final Value<bool> walkthroughShown;
  final Value<String> themeId;
  const AppSettingsCompanion({
    this.id = const Value.absent(),
    this.activeSystemId = const Value.absent(),
    this.wheelModel = const Value.absent(),
    this.hapticsEnabled = const Value.absent(),
    this.exportLabels = const Value.absent(),
    this.pdfPageSize = const Value.absent(),
    this.walkthroughShown = const Value.absent(),
    this.themeId = const Value.absent(),
  });
  AppSettingsCompanion.insert({
    this.id = const Value.absent(),
    this.activeSystemId = const Value.absent(),
    this.wheelModel = const Value.absent(),
    this.hapticsEnabled = const Value.absent(),
    this.exportLabels = const Value.absent(),
    this.pdfPageSize = const Value.absent(),
    this.walkthroughShown = const Value.absent(),
    this.themeId = const Value.absent(),
  });
  static Insertable<AppSettingsRow> custom({
    Expression<int>? id,
    Expression<String>? activeSystemId,
    Expression<String>? wheelModel,
    Expression<bool>? hapticsEnabled,
    Expression<String>? exportLabels,
    Expression<String>? pdfPageSize,
    Expression<bool>? walkthroughShown,
    Expression<String>? themeId,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (activeSystemId != null) 'active_system_id': activeSystemId,
      if (wheelModel != null) 'wheel_model': wheelModel,
      if (hapticsEnabled != null) 'haptics_enabled': hapticsEnabled,
      if (exportLabels != null) 'export_labels': exportLabels,
      if (pdfPageSize != null) 'pdf_page_size': pdfPageSize,
      if (walkthroughShown != null) 'walkthrough_shown': walkthroughShown,
      if (themeId != null) 'theme_id': themeId,
    });
  }

  AppSettingsCompanion copyWith({
    Value<int>? id,
    Value<String?>? activeSystemId,
    Value<WheelModel>? wheelModel,
    Value<bool>? hapticsEnabled,
    Value<String>? exportLabels,
    Value<PdfPageSize>? pdfPageSize,
    Value<bool>? walkthroughShown,
    Value<String>? themeId,
  }) {
    return AppSettingsCompanion(
      id: id ?? this.id,
      activeSystemId: activeSystemId ?? this.activeSystemId,
      wheelModel: wheelModel ?? this.wheelModel,
      hapticsEnabled: hapticsEnabled ?? this.hapticsEnabled,
      exportLabels: exportLabels ?? this.exportLabels,
      pdfPageSize: pdfPageSize ?? this.pdfPageSize,
      walkthroughShown: walkthroughShown ?? this.walkthroughShown,
      themeId: themeId ?? this.themeId,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (activeSystemId.present) {
      map['active_system_id'] = Variable<String>(activeSystemId.value);
    }
    if (wheelModel.present) {
      map['wheel_model'] = Variable<String>(
        $AppSettingsTable.$converterwheelModel.toSql(wheelModel.value),
      );
    }
    if (hapticsEnabled.present) {
      map['haptics_enabled'] = Variable<bool>(hapticsEnabled.value);
    }
    if (exportLabels.present) {
      map['export_labels'] = Variable<String>(exportLabels.value);
    }
    if (pdfPageSize.present) {
      map['pdf_page_size'] = Variable<String>(
        $AppSettingsTable.$converterpdfPageSize.toSql(pdfPageSize.value),
      );
    }
    if (walkthroughShown.present) {
      map['walkthrough_shown'] = Variable<bool>(walkthroughShown.value);
    }
    if (themeId.present) {
      map['theme_id'] = Variable<String>(themeId.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AppSettingsCompanion(')
          ..write('id: $id, ')
          ..write('activeSystemId: $activeSystemId, ')
          ..write('wheelModel: $wheelModel, ')
          ..write('hapticsEnabled: $hapticsEnabled, ')
          ..write('exportLabels: $exportLabels, ')
          ..write('pdfPageSize: $pdfPageSize, ')
          ..write('walkthroughShown: $walkthroughShown, ')
          ..write('themeId: $themeId')
          ..write(')'))
        .toString();
  }
}

class $CollectionsTable extends Collections
    with TableInfo<$CollectionsTable, CollectionRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CollectionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _systemIdMeta = const VerificationMeta(
    'systemId',
  );
  @override
  late final GeneratedColumn<String> systemId = GeneratedColumn<String>(
    'system_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _baseSetIdMeta = const VerificationMeta(
    'baseSetId',
  );
  @override
  late final GeneratedColumn<String> baseSetId = GeneratedColumn<String>(
    'base_set_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [systemId, baseSetId];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'collections';
  @override
  VerificationContext validateIntegrity(
    Insertable<CollectionRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('system_id')) {
      context.handle(
        _systemIdMeta,
        systemId.isAcceptableOrUnknown(data['system_id']!, _systemIdMeta),
      );
    } else if (isInserting) {
      context.missing(_systemIdMeta);
    }
    if (data.containsKey('base_set_id')) {
      context.handle(
        _baseSetIdMeta,
        baseSetId.isAcceptableOrUnknown(data['base_set_id']!, _baseSetIdMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {systemId};
  @override
  CollectionRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CollectionRow(
      systemId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}system_id'],
      )!,
      baseSetId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}base_set_id'],
      ),
    );
  }

  @override
  $CollectionsTable createAlias(String alias) {
    return $CollectionsTable(attachedDatabase, alias);
  }
}

class CollectionRow extends DataClass implements Insertable<CollectionRow> {
  final String systemId;

  /// The owned box, or null when only singles are owned.
  final String? baseSetId;
  const CollectionRow({required this.systemId, this.baseSetId});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['system_id'] = Variable<String>(systemId);
    if (!nullToAbsent || baseSetId != null) {
      map['base_set_id'] = Variable<String>(baseSetId);
    }
    return map;
  }

  CollectionsCompanion toCompanion(bool nullToAbsent) {
    return CollectionsCompanion(
      systemId: Value(systemId),
      baseSetId: baseSetId == null && nullToAbsent
          ? const Value.absent()
          : Value(baseSetId),
    );
  }

  factory CollectionRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CollectionRow(
      systemId: serializer.fromJson<String>(json['systemId']),
      baseSetId: serializer.fromJson<String?>(json['baseSetId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'systemId': serializer.toJson<String>(systemId),
      'baseSetId': serializer.toJson<String?>(baseSetId),
    };
  }

  CollectionRow copyWith({
    String? systemId,
    Value<String?> baseSetId = const Value.absent(),
  }) => CollectionRow(
    systemId: systemId ?? this.systemId,
    baseSetId: baseSetId.present ? baseSetId.value : this.baseSetId,
  );
  CollectionRow copyWithCompanion(CollectionsCompanion data) {
    return CollectionRow(
      systemId: data.systemId.present ? data.systemId.value : this.systemId,
      baseSetId: data.baseSetId.present ? data.baseSetId.value : this.baseSetId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CollectionRow(')
          ..write('systemId: $systemId, ')
          ..write('baseSetId: $baseSetId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(systemId, baseSetId);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CollectionRow &&
          other.systemId == this.systemId &&
          other.baseSetId == this.baseSetId);
}

class CollectionsCompanion extends UpdateCompanion<CollectionRow> {
  final Value<String> systemId;
  final Value<String?> baseSetId;
  final Value<int> rowid;
  const CollectionsCompanion({
    this.systemId = const Value.absent(),
    this.baseSetId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CollectionsCompanion.insert({
    required String systemId,
    this.baseSetId = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : systemId = Value(systemId);
  static Insertable<CollectionRow> custom({
    Expression<String>? systemId,
    Expression<String>? baseSetId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (systemId != null) 'system_id': systemId,
      if (baseSetId != null) 'base_set_id': baseSetId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CollectionsCompanion copyWith({
    Value<String>? systemId,
    Value<String?>? baseSetId,
    Value<int>? rowid,
  }) {
    return CollectionsCompanion(
      systemId: systemId ?? this.systemId,
      baseSetId: baseSetId ?? this.baseSetId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (systemId.present) {
      map['system_id'] = Variable<String>(systemId.value);
    }
    if (baseSetId.present) {
      map['base_set_id'] = Variable<String>(baseSetId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CollectionsCompanion(')
          ..write('systemId: $systemId, ')
          ..write('baseSetId: $baseSetId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CollectionChangesTable extends CollectionChanges
    with TableInfo<$CollectionChangesTable, CollectionChangeRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CollectionChangesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _systemIdMeta = const VerificationMeta(
    'systemId',
  );
  @override
  late final GeneratedColumn<String> systemId = GeneratedColumn<String>(
    'system_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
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
  @override
  late final GeneratedColumnWithTypeConverter<CollectionChangeKind, String>
  kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<CollectionChangeKind>($CollectionChangesTable.$converterkind);
  @override
  List<GeneratedColumn> get $columns => [systemId, code, kind];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'collection_changes';
  @override
  VerificationContext validateIntegrity(
    Insertable<CollectionChangeRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('system_id')) {
      context.handle(
        _systemIdMeta,
        systemId.isAcceptableOrUnknown(data['system_id']!, _systemIdMeta),
      );
    } else if (isInserting) {
      context.missing(_systemIdMeta);
    }
    if (data.containsKey('code')) {
      context.handle(
        _codeMeta,
        code.isAcceptableOrUnknown(data['code']!, _codeMeta),
      );
    } else if (isInserting) {
      context.missing(_codeMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {systemId, code};
  @override
  CollectionChangeRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CollectionChangeRow(
      systemId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}system_id'],
      )!,
      code: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}code'],
      )!,
      kind: $CollectionChangesTable.$converterkind.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}kind'],
        )!,
      ),
    );
  }

  @override
  $CollectionChangesTable createAlias(String alias) {
    return $CollectionChangesTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<CollectionChangeKind, String, String>
  $converterkind = const EnumNameConverter<CollectionChangeKind>(
    CollectionChangeKind.values,
  );
}

class CollectionChangeRow extends DataClass
    implements Insertable<CollectionChangeRow> {
  final String systemId;
  final String code;
  final CollectionChangeKind kind;
  const CollectionChangeRow({
    required this.systemId,
    required this.code,
    required this.kind,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['system_id'] = Variable<String>(systemId);
    map['code'] = Variable<String>(code);
    {
      map['kind'] = Variable<String>(
        $CollectionChangesTable.$converterkind.toSql(kind),
      );
    }
    return map;
  }

  CollectionChangesCompanion toCompanion(bool nullToAbsent) {
    return CollectionChangesCompanion(
      systemId: Value(systemId),
      code: Value(code),
      kind: Value(kind),
    );
  }

  factory CollectionChangeRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CollectionChangeRow(
      systemId: serializer.fromJson<String>(json['systemId']),
      code: serializer.fromJson<String>(json['code']),
      kind: $CollectionChangesTable.$converterkind.fromJson(
        serializer.fromJson<String>(json['kind']),
      ),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'systemId': serializer.toJson<String>(systemId),
      'code': serializer.toJson<String>(code),
      'kind': serializer.toJson<String>(
        $CollectionChangesTable.$converterkind.toJson(kind),
      ),
    };
  }

  CollectionChangeRow copyWith({
    String? systemId,
    String? code,
    CollectionChangeKind? kind,
  }) => CollectionChangeRow(
    systemId: systemId ?? this.systemId,
    code: code ?? this.code,
    kind: kind ?? this.kind,
  );
  CollectionChangeRow copyWithCompanion(CollectionChangesCompanion data) {
    return CollectionChangeRow(
      systemId: data.systemId.present ? data.systemId.value : this.systemId,
      code: data.code.present ? data.code.value : this.code,
      kind: data.kind.present ? data.kind.value : this.kind,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CollectionChangeRow(')
          ..write('systemId: $systemId, ')
          ..write('code: $code, ')
          ..write('kind: $kind')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(systemId, code, kind);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CollectionChangeRow &&
          other.systemId == this.systemId &&
          other.code == this.code &&
          other.kind == this.kind);
}

class CollectionChangesCompanion extends UpdateCompanion<CollectionChangeRow> {
  final Value<String> systemId;
  final Value<String> code;
  final Value<CollectionChangeKind> kind;
  final Value<int> rowid;
  const CollectionChangesCompanion({
    this.systemId = const Value.absent(),
    this.code = const Value.absent(),
    this.kind = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CollectionChangesCompanion.insert({
    required String systemId,
    required String code,
    required CollectionChangeKind kind,
    this.rowid = const Value.absent(),
  }) : systemId = Value(systemId),
       code = Value(code),
       kind = Value(kind);
  static Insertable<CollectionChangeRow> custom({
    Expression<String>? systemId,
    Expression<String>? code,
    Expression<String>? kind,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (systemId != null) 'system_id': systemId,
      if (code != null) 'code': code,
      if (kind != null) 'kind': kind,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CollectionChangesCompanion copyWith({
    Value<String>? systemId,
    Value<String>? code,
    Value<CollectionChangeKind>? kind,
    Value<int>? rowid,
  }) {
    return CollectionChangesCompanion(
      systemId: systemId ?? this.systemId,
      code: code ?? this.code,
      kind: kind ?? this.kind,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (systemId.present) {
      map['system_id'] = Variable<String>(systemId.value);
    }
    if (code.present) {
      map['code'] = Variable<String>(code.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(
        $CollectionChangesTable.$converterkind.toSql(kind.value),
      );
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CollectionChangesCompanion(')
          ..write('systemId: $systemId, ')
          ..write('code: $code, ')
          ..write('kind: $kind, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ColorOverridesTable extends ColorOverrides
    with TableInfo<$ColorOverridesTable, ColorOverrideRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ColorOverridesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _systemIdMeta = const VerificationMeta(
    'systemId',
  );
  @override
  late final GeneratedColumn<String> systemId = GeneratedColumn<String>(
    'system_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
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
  static const VerificationMeta _hexMeta = const VerificationMeta('hex');
  @override
  late final GeneratedColumn<String> hex = GeneratedColumn<String>(
    'hex',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sourceMeta = const VerificationMeta('source');
  @override
  late final GeneratedColumn<String> source = GeneratedColumn<String>(
    'source',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [systemId, code, hex, source];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'color_overrides';
  @override
  VerificationContext validateIntegrity(
    Insertable<ColorOverrideRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('system_id')) {
      context.handle(
        _systemIdMeta,
        systemId.isAcceptableOrUnknown(data['system_id']!, _systemIdMeta),
      );
    } else if (isInserting) {
      context.missing(_systemIdMeta);
    }
    if (data.containsKey('code')) {
      context.handle(
        _codeMeta,
        code.isAcceptableOrUnknown(data['code']!, _codeMeta),
      );
    } else if (isInserting) {
      context.missing(_codeMeta);
    }
    if (data.containsKey('hex')) {
      context.handle(
        _hexMeta,
        hex.isAcceptableOrUnknown(data['hex']!, _hexMeta),
      );
    } else if (isInserting) {
      context.missing(_hexMeta);
    }
    if (data.containsKey('source')) {
      context.handle(
        _sourceMeta,
        source.isAcceptableOrUnknown(data['source']!, _sourceMeta),
      );
    } else if (isInserting) {
      context.missing(_sourceMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {systemId, code};
  @override
  ColorOverrideRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ColorOverrideRow(
      systemId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}system_id'],
      )!,
      code: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}code'],
      )!,
      hex: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}hex'],
      )!,
      source: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source'],
      )!,
    );
  }

  @override
  $ColorOverridesTable createAlias(String alias) {
    return $ColorOverridesTable(attachedDatabase, alias);
  }
}

class ColorOverrideRow extends DataClass
    implements Insertable<ColorOverrideRow> {
  final String systemId;
  final String code;
  final String hex;
  final String source;
  const ColorOverrideRow({
    required this.systemId,
    required this.code,
    required this.hex,
    required this.source,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['system_id'] = Variable<String>(systemId);
    map['code'] = Variable<String>(code);
    map['hex'] = Variable<String>(hex);
    map['source'] = Variable<String>(source);
    return map;
  }

  ColorOverridesCompanion toCompanion(bool nullToAbsent) {
    return ColorOverridesCompanion(
      systemId: Value(systemId),
      code: Value(code),
      hex: Value(hex),
      source: Value(source),
    );
  }

  factory ColorOverrideRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ColorOverrideRow(
      systemId: serializer.fromJson<String>(json['systemId']),
      code: serializer.fromJson<String>(json['code']),
      hex: serializer.fromJson<String>(json['hex']),
      source: serializer.fromJson<String>(json['source']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'systemId': serializer.toJson<String>(systemId),
      'code': serializer.toJson<String>(code),
      'hex': serializer.toJson<String>(hex),
      'source': serializer.toJson<String>(source),
    };
  }

  ColorOverrideRow copyWith({
    String? systemId,
    String? code,
    String? hex,
    String? source,
  }) => ColorOverrideRow(
    systemId: systemId ?? this.systemId,
    code: code ?? this.code,
    hex: hex ?? this.hex,
    source: source ?? this.source,
  );
  ColorOverrideRow copyWithCompanion(ColorOverridesCompanion data) {
    return ColorOverrideRow(
      systemId: data.systemId.present ? data.systemId.value : this.systemId,
      code: data.code.present ? data.code.value : this.code,
      hex: data.hex.present ? data.hex.value : this.hex,
      source: data.source.present ? data.source.value : this.source,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ColorOverrideRow(')
          ..write('systemId: $systemId, ')
          ..write('code: $code, ')
          ..write('hex: $hex, ')
          ..write('source: $source')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(systemId, code, hex, source);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ColorOverrideRow &&
          other.systemId == this.systemId &&
          other.code == this.code &&
          other.hex == this.hex &&
          other.source == this.source);
}

class ColorOverridesCompanion extends UpdateCompanion<ColorOverrideRow> {
  final Value<String> systemId;
  final Value<String> code;
  final Value<String> hex;
  final Value<String> source;
  final Value<int> rowid;
  const ColorOverridesCompanion({
    this.systemId = const Value.absent(),
    this.code = const Value.absent(),
    this.hex = const Value.absent(),
    this.source = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ColorOverridesCompanion.insert({
    required String systemId,
    required String code,
    required String hex,
    required String source,
    this.rowid = const Value.absent(),
  }) : systemId = Value(systemId),
       code = Value(code),
       hex = Value(hex),
       source = Value(source);
  static Insertable<ColorOverrideRow> custom({
    Expression<String>? systemId,
    Expression<String>? code,
    Expression<String>? hex,
    Expression<String>? source,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (systemId != null) 'system_id': systemId,
      if (code != null) 'code': code,
      if (hex != null) 'hex': hex,
      if (source != null) 'source': source,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ColorOverridesCompanion copyWith({
    Value<String>? systemId,
    Value<String>? code,
    Value<String>? hex,
    Value<String>? source,
    Value<int>? rowid,
  }) {
    return ColorOverridesCompanion(
      systemId: systemId ?? this.systemId,
      code: code ?? this.code,
      hex: hex ?? this.hex,
      source: source ?? this.source,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (systemId.present) {
      map['system_id'] = Variable<String>(systemId.value);
    }
    if (code.present) {
      map['code'] = Variable<String>(code.value);
    }
    if (hex.present) {
      map['hex'] = Variable<String>(hex.value);
    }
    if (source.present) {
      map['source'] = Variable<String>(source.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ColorOverridesCompanion(')
          ..write('systemId: $systemId, ')
          ..write('code: $code, ')
          ..write('hex: $hex, ')
          ..write('source: $source, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SwatchesTable extends Swatches
    with TableInfo<$SwatchesTable, SwatchRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SwatchesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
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
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _systemIdMeta = const VerificationMeta(
    'systemId',
  );
  @override
  late final GeneratedColumn<String> systemId = GeneratedColumn<String>(
    'system_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<SwatchSource, String> source =
      GeneratedColumn<String>(
        'source',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<SwatchSource>($SwatchesTable.$convertersource);
  @override
  late final GeneratedColumnWithTypeConverter<HarmonyType?, String>
  harmonyType = GeneratedColumn<String>(
    'harmony_type',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  ).withConverter<HarmonyType?>($SwatchesTable.$converterharmonyTypen);
  static const VerificationMeta _thumbnailMeta = const VerificationMeta(
    'thumbnail',
  );
  @override
  late final GeneratedColumn<String> thumbnail = GeneratedColumn<String>(
    'thumbnail',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    createdAt,
    updatedAt,
    systemId,
    source,
    harmonyType,
    thumbnail,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'swatches';
  @override
  VerificationContext validateIntegrity(
    Insertable<SwatchRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('system_id')) {
      context.handle(
        _systemIdMeta,
        systemId.isAcceptableOrUnknown(data['system_id']!, _systemIdMeta),
      );
    } else if (isInserting) {
      context.missing(_systemIdMeta);
    }
    if (data.containsKey('thumbnail')) {
      context.handle(
        _thumbnailMeta,
        thumbnail.isAcceptableOrUnknown(data['thumbnail']!, _thumbnailMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SwatchRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SwatchRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
      systemId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}system_id'],
      )!,
      source: $SwatchesTable.$convertersource.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}source'],
        )!,
      ),
      harmonyType: $SwatchesTable.$converterharmonyTypen.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}harmony_type'],
        ),
      ),
      thumbnail: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}thumbnail'],
      ),
    );
  }

  @override
  $SwatchesTable createAlias(String alias) {
    return $SwatchesTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<SwatchSource, String, String> $convertersource =
      const EnumNameConverter<SwatchSource>(SwatchSource.values);
  static JsonTypeConverter2<HarmonyType, String, String> $converterharmonyType =
      const EnumNameConverter<HarmonyType>(HarmonyType.values);
  static JsonTypeConverter2<HarmonyType?, String?, String?>
  $converterharmonyTypen = JsonTypeConverter2.asNullable($converterharmonyType);
}

class SwatchRow extends DataClass implements Insertable<SwatchRow> {
  final int id;
  final String name;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String systemId;
  final SwatchSource source;
  final HarmonyType? harmonyType;

  /// File name of the swatch's thumbnail in the swatches folder, or null.
  final String? thumbnail;
  const SwatchRow({
    required this.id,
    required this.name,
    required this.createdAt,
    required this.updatedAt,
    required this.systemId,
    required this.source,
    this.harmonyType,
    this.thumbnail,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    map['system_id'] = Variable<String>(systemId);
    {
      map['source'] = Variable<String>(
        $SwatchesTable.$convertersource.toSql(source),
      );
    }
    if (!nullToAbsent || harmonyType != null) {
      map['harmony_type'] = Variable<String>(
        $SwatchesTable.$converterharmonyTypen.toSql(harmonyType),
      );
    }
    if (!nullToAbsent || thumbnail != null) {
      map['thumbnail'] = Variable<String>(thumbnail);
    }
    return map;
  }

  SwatchesCompanion toCompanion(bool nullToAbsent) {
    return SwatchesCompanion(
      id: Value(id),
      name: Value(name),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      systemId: Value(systemId),
      source: Value(source),
      harmonyType: harmonyType == null && nullToAbsent
          ? const Value.absent()
          : Value(harmonyType),
      thumbnail: thumbnail == null && nullToAbsent
          ? const Value.absent()
          : Value(thumbnail),
    );
  }

  factory SwatchRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SwatchRow(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      systemId: serializer.fromJson<String>(json['systemId']),
      source: $SwatchesTable.$convertersource.fromJson(
        serializer.fromJson<String>(json['source']),
      ),
      harmonyType: $SwatchesTable.$converterharmonyTypen.fromJson(
        serializer.fromJson<String?>(json['harmonyType']),
      ),
      thumbnail: serializer.fromJson<String?>(json['thumbnail']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'systemId': serializer.toJson<String>(systemId),
      'source': serializer.toJson<String>(
        $SwatchesTable.$convertersource.toJson(source),
      ),
      'harmonyType': serializer.toJson<String?>(
        $SwatchesTable.$converterharmonyTypen.toJson(harmonyType),
      ),
      'thumbnail': serializer.toJson<String?>(thumbnail),
    };
  }

  SwatchRow copyWith({
    int? id,
    String? name,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? systemId,
    SwatchSource? source,
    Value<HarmonyType?> harmonyType = const Value.absent(),
    Value<String?> thumbnail = const Value.absent(),
  }) => SwatchRow(
    id: id ?? this.id,
    name: name ?? this.name,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    systemId: systemId ?? this.systemId,
    source: source ?? this.source,
    harmonyType: harmonyType.present ? harmonyType.value : this.harmonyType,
    thumbnail: thumbnail.present ? thumbnail.value : this.thumbnail,
  );
  SwatchRow copyWithCompanion(SwatchesCompanion data) {
    return SwatchRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      systemId: data.systemId.present ? data.systemId.value : this.systemId,
      source: data.source.present ? data.source.value : this.source,
      harmonyType: data.harmonyType.present
          ? data.harmonyType.value
          : this.harmonyType,
      thumbnail: data.thumbnail.present ? data.thumbnail.value : this.thumbnail,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SwatchRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('systemId: $systemId, ')
          ..write('source: $source, ')
          ..write('harmonyType: $harmonyType, ')
          ..write('thumbnail: $thumbnail')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    createdAt,
    updatedAt,
    systemId,
    source,
    harmonyType,
    thumbnail,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SwatchRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.systemId == this.systemId &&
          other.source == this.source &&
          other.harmonyType == this.harmonyType &&
          other.thumbnail == this.thumbnail);
}

class SwatchesCompanion extends UpdateCompanion<SwatchRow> {
  final Value<int> id;
  final Value<String> name;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<String> systemId;
  final Value<SwatchSource> source;
  final Value<HarmonyType?> harmonyType;
  final Value<String?> thumbnail;
  const SwatchesCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.systemId = const Value.absent(),
    this.source = const Value.absent(),
    this.harmonyType = const Value.absent(),
    this.thumbnail = const Value.absent(),
  });
  SwatchesCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    required DateTime createdAt,
    required DateTime updatedAt,
    required String systemId,
    required SwatchSource source,
    this.harmonyType = const Value.absent(),
    this.thumbnail = const Value.absent(),
  }) : name = Value(name),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt),
       systemId = Value(systemId),
       source = Value(source);
  static Insertable<SwatchRow> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<String>? systemId,
    Expression<String>? source,
    Expression<String>? harmonyType,
    Expression<String>? thumbnail,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (systemId != null) 'system_id': systemId,
      if (source != null) 'source': source,
      if (harmonyType != null) 'harmony_type': harmonyType,
      if (thumbnail != null) 'thumbnail': thumbnail,
    });
  }

  SwatchesCompanion copyWith({
    Value<int>? id,
    Value<String>? name,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<String>? systemId,
    Value<SwatchSource>? source,
    Value<HarmonyType?>? harmonyType,
    Value<String?>? thumbnail,
  }) {
    return SwatchesCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      systemId: systemId ?? this.systemId,
      source: source ?? this.source,
      harmonyType: harmonyType ?? this.harmonyType,
      thumbnail: thumbnail ?? this.thumbnail,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (systemId.present) {
      map['system_id'] = Variable<String>(systemId.value);
    }
    if (source.present) {
      map['source'] = Variable<String>(
        $SwatchesTable.$convertersource.toSql(source.value),
      );
    }
    if (harmonyType.present) {
      map['harmony_type'] = Variable<String>(
        $SwatchesTable.$converterharmonyTypen.toSql(harmonyType.value),
      );
    }
    if (thumbnail.present) {
      map['thumbnail'] = Variable<String>(thumbnail.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SwatchesCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('systemId: $systemId, ')
          ..write('source: $source, ')
          ..write('harmonyType: $harmonyType, ')
          ..write('thumbnail: $thumbnail')
          ..write(')'))
        .toString();
  }
}

class $SwatchEntriesTable extends SwatchEntries
    with TableInfo<$SwatchEntriesTable, SwatchEntryRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SwatchEntriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _swatchIdMeta = const VerificationMeta(
    'swatchId',
  );
  @override
  late final GeneratedColumn<int> swatchId = GeneratedColumn<int>(
    'swatch_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _positionMeta = const VerificationMeta(
    'position',
  );
  @override
  late final GeneratedColumn<int> position = GeneratedColumn<int>(
    'position',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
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
  static const VerificationMeta _hexMeta = const VerificationMeta('hex');
  @override
  late final GeneratedColumn<String> hex = GeneratedColumn<String>(
    'hex',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _originalHexMeta = const VerificationMeta(
    'originalHex',
  );
  @override
  late final GeneratedColumn<String> originalHex = GeneratedColumn<String>(
    'original_hex',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _candidatesMeta = const VerificationMeta(
    'candidates',
  );
  @override
  late final GeneratedColumn<String> candidates = GeneratedColumn<String>(
    'candidates',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    swatchId,
    position,
    code,
    name,
    hex,
    originalHex,
    note,
    candidates,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'swatch_entries';
  @override
  VerificationContext validateIntegrity(
    Insertable<SwatchEntryRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('swatch_id')) {
      context.handle(
        _swatchIdMeta,
        swatchId.isAcceptableOrUnknown(data['swatch_id']!, _swatchIdMeta),
      );
    } else if (isInserting) {
      context.missing(_swatchIdMeta);
    }
    if (data.containsKey('position')) {
      context.handle(
        _positionMeta,
        position.isAcceptableOrUnknown(data['position']!, _positionMeta),
      );
    } else if (isInserting) {
      context.missing(_positionMeta);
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
    if (data.containsKey('hex')) {
      context.handle(
        _hexMeta,
        hex.isAcceptableOrUnknown(data['hex']!, _hexMeta),
      );
    } else if (isInserting) {
      context.missing(_hexMeta);
    }
    if (data.containsKey('original_hex')) {
      context.handle(
        _originalHexMeta,
        originalHex.isAcceptableOrUnknown(
          data['original_hex']!,
          _originalHexMeta,
        ),
      );
    }
    if (data.containsKey('note')) {
      context.handle(
        _noteMeta,
        note.isAcceptableOrUnknown(data['note']!, _noteMeta),
      );
    }
    if (data.containsKey('candidates')) {
      context.handle(
        _candidatesMeta,
        candidates.isAcceptableOrUnknown(data['candidates']!, _candidatesMeta),
      );
    } else if (isInserting) {
      context.missing(_candidatesMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {swatchId, position};
  @override
  SwatchEntryRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SwatchEntryRow(
      swatchId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}swatch_id'],
      )!,
      position: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}position'],
      )!,
      code: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}code'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      hex: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}hex'],
      )!,
      originalHex: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}original_hex'],
      ),
      note: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}note'],
      ),
      candidates: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}candidates'],
      )!,
    );
  }

  @override
  $SwatchEntriesTable createAlias(String alias) {
    return $SwatchEntriesTable(attachedDatabase, alias);
  }
}

class SwatchEntryRow extends DataClass implements Insertable<SwatchEntryRow> {
  final int swatchId;

  /// 0-based position in the swatch.
  final int position;
  final String code;
  final String name;
  final String hex;
  final String? originalHex;
  final String? note;

  /// The top-3 candidates as a JSON list.
  final String candidates;
  const SwatchEntryRow({
    required this.swatchId,
    required this.position,
    required this.code,
    required this.name,
    required this.hex,
    this.originalHex,
    this.note,
    required this.candidates,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['swatch_id'] = Variable<int>(swatchId);
    map['position'] = Variable<int>(position);
    map['code'] = Variable<String>(code);
    map['name'] = Variable<String>(name);
    map['hex'] = Variable<String>(hex);
    if (!nullToAbsent || originalHex != null) {
      map['original_hex'] = Variable<String>(originalHex);
    }
    if (!nullToAbsent || note != null) {
      map['note'] = Variable<String>(note);
    }
    map['candidates'] = Variable<String>(candidates);
    return map;
  }

  SwatchEntriesCompanion toCompanion(bool nullToAbsent) {
    return SwatchEntriesCompanion(
      swatchId: Value(swatchId),
      position: Value(position),
      code: Value(code),
      name: Value(name),
      hex: Value(hex),
      originalHex: originalHex == null && nullToAbsent
          ? const Value.absent()
          : Value(originalHex),
      note: note == null && nullToAbsent ? const Value.absent() : Value(note),
      candidates: Value(candidates),
    );
  }

  factory SwatchEntryRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SwatchEntryRow(
      swatchId: serializer.fromJson<int>(json['swatchId']),
      position: serializer.fromJson<int>(json['position']),
      code: serializer.fromJson<String>(json['code']),
      name: serializer.fromJson<String>(json['name']),
      hex: serializer.fromJson<String>(json['hex']),
      originalHex: serializer.fromJson<String?>(json['originalHex']),
      note: serializer.fromJson<String?>(json['note']),
      candidates: serializer.fromJson<String>(json['candidates']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'swatchId': serializer.toJson<int>(swatchId),
      'position': serializer.toJson<int>(position),
      'code': serializer.toJson<String>(code),
      'name': serializer.toJson<String>(name),
      'hex': serializer.toJson<String>(hex),
      'originalHex': serializer.toJson<String?>(originalHex),
      'note': serializer.toJson<String?>(note),
      'candidates': serializer.toJson<String>(candidates),
    };
  }

  SwatchEntryRow copyWith({
    int? swatchId,
    int? position,
    String? code,
    String? name,
    String? hex,
    Value<String?> originalHex = const Value.absent(),
    Value<String?> note = const Value.absent(),
    String? candidates,
  }) => SwatchEntryRow(
    swatchId: swatchId ?? this.swatchId,
    position: position ?? this.position,
    code: code ?? this.code,
    name: name ?? this.name,
    hex: hex ?? this.hex,
    originalHex: originalHex.present ? originalHex.value : this.originalHex,
    note: note.present ? note.value : this.note,
    candidates: candidates ?? this.candidates,
  );
  SwatchEntryRow copyWithCompanion(SwatchEntriesCompanion data) {
    return SwatchEntryRow(
      swatchId: data.swatchId.present ? data.swatchId.value : this.swatchId,
      position: data.position.present ? data.position.value : this.position,
      code: data.code.present ? data.code.value : this.code,
      name: data.name.present ? data.name.value : this.name,
      hex: data.hex.present ? data.hex.value : this.hex,
      originalHex: data.originalHex.present
          ? data.originalHex.value
          : this.originalHex,
      note: data.note.present ? data.note.value : this.note,
      candidates: data.candidates.present
          ? data.candidates.value
          : this.candidates,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SwatchEntryRow(')
          ..write('swatchId: $swatchId, ')
          ..write('position: $position, ')
          ..write('code: $code, ')
          ..write('name: $name, ')
          ..write('hex: $hex, ')
          ..write('originalHex: $originalHex, ')
          ..write('note: $note, ')
          ..write('candidates: $candidates')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    swatchId,
    position,
    code,
    name,
    hex,
    originalHex,
    note,
    candidates,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SwatchEntryRow &&
          other.swatchId == this.swatchId &&
          other.position == this.position &&
          other.code == this.code &&
          other.name == this.name &&
          other.hex == this.hex &&
          other.originalHex == this.originalHex &&
          other.note == this.note &&
          other.candidates == this.candidates);
}

class SwatchEntriesCompanion extends UpdateCompanion<SwatchEntryRow> {
  final Value<int> swatchId;
  final Value<int> position;
  final Value<String> code;
  final Value<String> name;
  final Value<String> hex;
  final Value<String?> originalHex;
  final Value<String?> note;
  final Value<String> candidates;
  final Value<int> rowid;
  const SwatchEntriesCompanion({
    this.swatchId = const Value.absent(),
    this.position = const Value.absent(),
    this.code = const Value.absent(),
    this.name = const Value.absent(),
    this.hex = const Value.absent(),
    this.originalHex = const Value.absent(),
    this.note = const Value.absent(),
    this.candidates = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SwatchEntriesCompanion.insert({
    required int swatchId,
    required int position,
    required String code,
    required String name,
    required String hex,
    this.originalHex = const Value.absent(),
    this.note = const Value.absent(),
    required String candidates,
    this.rowid = const Value.absent(),
  }) : swatchId = Value(swatchId),
       position = Value(position),
       code = Value(code),
       name = Value(name),
       hex = Value(hex),
       candidates = Value(candidates);
  static Insertable<SwatchEntryRow> custom({
    Expression<int>? swatchId,
    Expression<int>? position,
    Expression<String>? code,
    Expression<String>? name,
    Expression<String>? hex,
    Expression<String>? originalHex,
    Expression<String>? note,
    Expression<String>? candidates,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (swatchId != null) 'swatch_id': swatchId,
      if (position != null) 'position': position,
      if (code != null) 'code': code,
      if (name != null) 'name': name,
      if (hex != null) 'hex': hex,
      if (originalHex != null) 'original_hex': originalHex,
      if (note != null) 'note': note,
      if (candidates != null) 'candidates': candidates,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SwatchEntriesCompanion copyWith({
    Value<int>? swatchId,
    Value<int>? position,
    Value<String>? code,
    Value<String>? name,
    Value<String>? hex,
    Value<String?>? originalHex,
    Value<String?>? note,
    Value<String>? candidates,
    Value<int>? rowid,
  }) {
    return SwatchEntriesCompanion(
      swatchId: swatchId ?? this.swatchId,
      position: position ?? this.position,
      code: code ?? this.code,
      name: name ?? this.name,
      hex: hex ?? this.hex,
      originalHex: originalHex ?? this.originalHex,
      note: note ?? this.note,
      candidates: candidates ?? this.candidates,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (swatchId.present) {
      map['swatch_id'] = Variable<int>(swatchId.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    if (code.present) {
      map['code'] = Variable<String>(code.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (hex.present) {
      map['hex'] = Variable<String>(hex.value);
    }
    if (originalHex.present) {
      map['original_hex'] = Variable<String>(originalHex.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (candidates.present) {
      map['candidates'] = Variable<String>(candidates.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SwatchEntriesCompanion(')
          ..write('swatchId: $swatchId, ')
          ..write('position: $position, ')
          ..write('code: $code, ')
          ..write('name: $name, ')
          ..write('hex: $hex, ')
          ..write('originalHex: $originalHex, ')
          ..write('note: $note, ')
          ..write('candidates: $candidates, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $AppSettingsTable appSettings = $AppSettingsTable(this);
  late final $CollectionsTable collections = $CollectionsTable(this);
  late final $CollectionChangesTable collectionChanges =
      $CollectionChangesTable(this);
  late final $ColorOverridesTable colorOverrides = $ColorOverridesTable(this);
  late final $SwatchesTable swatches = $SwatchesTable(this);
  late final $SwatchEntriesTable swatchEntries = $SwatchEntriesTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    appSettings,
    collections,
    collectionChanges,
    colorOverrides,
    swatches,
    swatchEntries,
  ];
}

typedef $$AppSettingsTableCreateCompanionBuilder =
    AppSettingsCompanion Function({
      Value<int> id,
      Value<String?> activeSystemId,
      Value<WheelModel> wheelModel,
      Value<bool> hapticsEnabled,
      Value<String> exportLabels,
      Value<PdfPageSize> pdfPageSize,
      Value<bool> walkthroughShown,
      Value<String> themeId,
    });
typedef $$AppSettingsTableUpdateCompanionBuilder =
    AppSettingsCompanion Function({
      Value<int> id,
      Value<String?> activeSystemId,
      Value<WheelModel> wheelModel,
      Value<bool> hapticsEnabled,
      Value<String> exportLabels,
      Value<PdfPageSize> pdfPageSize,
      Value<bool> walkthroughShown,
      Value<String> themeId,
    });

class $$AppSettingsTableFilterComposer
    extends Composer<_$AppDatabase, $AppSettingsTable> {
  $$AppSettingsTableFilterComposer({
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

  ColumnFilters<String> get activeSystemId => $composableBuilder(
    column: $table.activeSystemId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<WheelModel, WheelModel, String>
  get wheelModel => $composableBuilder(
    column: $table.wheelModel,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<bool> get hapticsEnabled => $composableBuilder(
    column: $table.hapticsEnabled,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get exportLabels => $composableBuilder(
    column: $table.exportLabels,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<PdfPageSize, PdfPageSize, String>
  get pdfPageSize => $composableBuilder(
    column: $table.pdfPageSize,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<bool> get walkthroughShown => $composableBuilder(
    column: $table.walkthroughShown,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get themeId => $composableBuilder(
    column: $table.themeId,
    builder: (column) => ColumnFilters(column),
  );
}

class $$AppSettingsTableOrderingComposer
    extends Composer<_$AppDatabase, $AppSettingsTable> {
  $$AppSettingsTableOrderingComposer({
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

  ColumnOrderings<String> get activeSystemId => $composableBuilder(
    column: $table.activeSystemId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get wheelModel => $composableBuilder(
    column: $table.wheelModel,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get hapticsEnabled => $composableBuilder(
    column: $table.hapticsEnabled,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get exportLabels => $composableBuilder(
    column: $table.exportLabels,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get pdfPageSize => $composableBuilder(
    column: $table.pdfPageSize,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get walkthroughShown => $composableBuilder(
    column: $table.walkthroughShown,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get themeId => $composableBuilder(
    column: $table.themeId,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$AppSettingsTableAnnotationComposer
    extends Composer<_$AppDatabase, $AppSettingsTable> {
  $$AppSettingsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get activeSystemId => $composableBuilder(
    column: $table.activeSystemId,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<WheelModel, String> get wheelModel =>
      $composableBuilder(
        column: $table.wheelModel,
        builder: (column) => column,
      );

  GeneratedColumn<bool> get hapticsEnabled => $composableBuilder(
    column: $table.hapticsEnabled,
    builder: (column) => column,
  );

  GeneratedColumn<String> get exportLabels => $composableBuilder(
    column: $table.exportLabels,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<PdfPageSize, String> get pdfPageSize =>
      $composableBuilder(
        column: $table.pdfPageSize,
        builder: (column) => column,
      );

  GeneratedColumn<bool> get walkthroughShown => $composableBuilder(
    column: $table.walkthroughShown,
    builder: (column) => column,
  );

  GeneratedColumn<String> get themeId =>
      $composableBuilder(column: $table.themeId, builder: (column) => column);
}

class $$AppSettingsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $AppSettingsTable,
          AppSettingsRow,
          $$AppSettingsTableFilterComposer,
          $$AppSettingsTableOrderingComposer,
          $$AppSettingsTableAnnotationComposer,
          $$AppSettingsTableCreateCompanionBuilder,
          $$AppSettingsTableUpdateCompanionBuilder,
          (
            AppSettingsRow,
            BaseReferences<_$AppDatabase, $AppSettingsTable, AppSettingsRow>,
          ),
          AppSettingsRow,
          PrefetchHooks Function()
        > {
  $$AppSettingsTableTableManager(_$AppDatabase db, $AppSettingsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AppSettingsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AppSettingsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AppSettingsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String?> activeSystemId = const Value.absent(),
                Value<WheelModel> wheelModel = const Value.absent(),
                Value<bool> hapticsEnabled = const Value.absent(),
                Value<String> exportLabels = const Value.absent(),
                Value<PdfPageSize> pdfPageSize = const Value.absent(),
                Value<bool> walkthroughShown = const Value.absent(),
                Value<String> themeId = const Value.absent(),
              }) => AppSettingsCompanion(
                id: id,
                activeSystemId: activeSystemId,
                wheelModel: wheelModel,
                hapticsEnabled: hapticsEnabled,
                exportLabels: exportLabels,
                pdfPageSize: pdfPageSize,
                walkthroughShown: walkthroughShown,
                themeId: themeId,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String?> activeSystemId = const Value.absent(),
                Value<WheelModel> wheelModel = const Value.absent(),
                Value<bool> hapticsEnabled = const Value.absent(),
                Value<String> exportLabels = const Value.absent(),
                Value<PdfPageSize> pdfPageSize = const Value.absent(),
                Value<bool> walkthroughShown = const Value.absent(),
                Value<String> themeId = const Value.absent(),
              }) => AppSettingsCompanion.insert(
                id: id,
                activeSystemId: activeSystemId,
                wheelModel: wheelModel,
                hapticsEnabled: hapticsEnabled,
                exportLabels: exportLabels,
                pdfPageSize: pdfPageSize,
                walkthroughShown: walkthroughShown,
                themeId: themeId,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$AppSettingsTable, AppSettingsRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $AppSettingsTable,
                    AppSettingsRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$AppSettingsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $AppSettingsTable,
      AppSettingsRow,
      $$AppSettingsTableFilterComposer,
      $$AppSettingsTableOrderingComposer,
      $$AppSettingsTableAnnotationComposer,
      $$AppSettingsTableCreateCompanionBuilder,
      $$AppSettingsTableUpdateCompanionBuilder,
      (
        AppSettingsRow,
        BaseReferences<_$AppDatabase, $AppSettingsTable, AppSettingsRow>,
      ),
      AppSettingsRow,
      PrefetchHooks Function()
    >;
typedef $$CollectionsTableCreateCompanionBuilder =
    CollectionsCompanion Function({
      required String systemId,
      Value<String?> baseSetId,
      Value<int> rowid,
    });
typedef $$CollectionsTableUpdateCompanionBuilder =
    CollectionsCompanion Function({
      Value<String> systemId,
      Value<String?> baseSetId,
      Value<int> rowid,
    });

class $$CollectionsTableFilterComposer
    extends Composer<_$AppDatabase, $CollectionsTable> {
  $$CollectionsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get systemId => $composableBuilder(
    column: $table.systemId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get baseSetId => $composableBuilder(
    column: $table.baseSetId,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CollectionsTableOrderingComposer
    extends Composer<_$AppDatabase, $CollectionsTable> {
  $$CollectionsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get systemId => $composableBuilder(
    column: $table.systemId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get baseSetId => $composableBuilder(
    column: $table.baseSetId,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CollectionsTableAnnotationComposer
    extends Composer<_$AppDatabase, $CollectionsTable> {
  $$CollectionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get systemId =>
      $composableBuilder(column: $table.systemId, builder: (column) => column);

  GeneratedColumn<String> get baseSetId =>
      $composableBuilder(column: $table.baseSetId, builder: (column) => column);
}

class $$CollectionsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CollectionsTable,
          CollectionRow,
          $$CollectionsTableFilterComposer,
          $$CollectionsTableOrderingComposer,
          $$CollectionsTableAnnotationComposer,
          $$CollectionsTableCreateCompanionBuilder,
          $$CollectionsTableUpdateCompanionBuilder,
          (
            CollectionRow,
            BaseReferences<_$AppDatabase, $CollectionsTable, CollectionRow>,
          ),
          CollectionRow,
          PrefetchHooks Function()
        > {
  $$CollectionsTableTableManager(_$AppDatabase db, $CollectionsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CollectionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CollectionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CollectionsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> systemId = const Value.absent(),
                Value<String?> baseSetId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CollectionsCompanion(
                systemId: systemId,
                baseSetId: baseSetId,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String systemId,
                Value<String?> baseSetId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CollectionsCompanion.insert(
                systemId: systemId,
                baseSetId: baseSetId,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CollectionsTable, CollectionRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $CollectionsTable,
                    CollectionRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CollectionsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CollectionsTable,
      CollectionRow,
      $$CollectionsTableFilterComposer,
      $$CollectionsTableOrderingComposer,
      $$CollectionsTableAnnotationComposer,
      $$CollectionsTableCreateCompanionBuilder,
      $$CollectionsTableUpdateCompanionBuilder,
      (
        CollectionRow,
        BaseReferences<_$AppDatabase, $CollectionsTable, CollectionRow>,
      ),
      CollectionRow,
      PrefetchHooks Function()
    >;
typedef $$CollectionChangesTableCreateCompanionBuilder =
    CollectionChangesCompanion Function({
      required String systemId,
      required String code,
      required CollectionChangeKind kind,
      Value<int> rowid,
    });
typedef $$CollectionChangesTableUpdateCompanionBuilder =
    CollectionChangesCompanion Function({
      Value<String> systemId,
      Value<String> code,
      Value<CollectionChangeKind> kind,
      Value<int> rowid,
    });

class $$CollectionChangesTableFilterComposer
    extends Composer<_$AppDatabase, $CollectionChangesTable> {
  $$CollectionChangesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get systemId => $composableBuilder(
    column: $table.systemId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get code => $composableBuilder(
    column: $table.code,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<
    CollectionChangeKind,
    CollectionChangeKind,
    String
  >
  get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );
}

class $$CollectionChangesTableOrderingComposer
    extends Composer<_$AppDatabase, $CollectionChangesTable> {
  $$CollectionChangesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get systemId => $composableBuilder(
    column: $table.systemId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get code => $composableBuilder(
    column: $table.code,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CollectionChangesTableAnnotationComposer
    extends Composer<_$AppDatabase, $CollectionChangesTable> {
  $$CollectionChangesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get systemId =>
      $composableBuilder(column: $table.systemId, builder: (column) => column);

  GeneratedColumn<String> get code =>
      $composableBuilder(column: $table.code, builder: (column) => column);

  GeneratedColumnWithTypeConverter<CollectionChangeKind, String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);
}

class $$CollectionChangesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CollectionChangesTable,
          CollectionChangeRow,
          $$CollectionChangesTableFilterComposer,
          $$CollectionChangesTableOrderingComposer,
          $$CollectionChangesTableAnnotationComposer,
          $$CollectionChangesTableCreateCompanionBuilder,
          $$CollectionChangesTableUpdateCompanionBuilder,
          (
            CollectionChangeRow,
            BaseReferences<
              _$AppDatabase,
              $CollectionChangesTable,
              CollectionChangeRow
            >,
          ),
          CollectionChangeRow,
          PrefetchHooks Function()
        > {
  $$CollectionChangesTableTableManager(
    _$AppDatabase db,
    $CollectionChangesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CollectionChangesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CollectionChangesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CollectionChangesTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> systemId = const Value.absent(),
                Value<String> code = const Value.absent(),
                Value<CollectionChangeKind> kind = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CollectionChangesCompanion(
                systemId: systemId,
                code: code,
                kind: kind,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String systemId,
                required String code,
                required CollectionChangeKind kind,
                Value<int> rowid = const Value.absent(),
              }) => CollectionChangesCompanion.insert(
                systemId: systemId,
                code: code,
                kind: kind,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CollectionChangesTable, CollectionChangeRow>(
                    table,
                  ),
                  BaseReferences<
                    _$AppDatabase,
                    $CollectionChangesTable,
                    CollectionChangeRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CollectionChangesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CollectionChangesTable,
      CollectionChangeRow,
      $$CollectionChangesTableFilterComposer,
      $$CollectionChangesTableOrderingComposer,
      $$CollectionChangesTableAnnotationComposer,
      $$CollectionChangesTableCreateCompanionBuilder,
      $$CollectionChangesTableUpdateCompanionBuilder,
      (
        CollectionChangeRow,
        BaseReferences<
          _$AppDatabase,
          $CollectionChangesTable,
          CollectionChangeRow
        >,
      ),
      CollectionChangeRow,
      PrefetchHooks Function()
    >;
typedef $$ColorOverridesTableCreateCompanionBuilder =
    ColorOverridesCompanion Function({
      required String systemId,
      required String code,
      required String hex,
      required String source,
      Value<int> rowid,
    });
typedef $$ColorOverridesTableUpdateCompanionBuilder =
    ColorOverridesCompanion Function({
      Value<String> systemId,
      Value<String> code,
      Value<String> hex,
      Value<String> source,
      Value<int> rowid,
    });

class $$ColorOverridesTableFilterComposer
    extends Composer<_$AppDatabase, $ColorOverridesTable> {
  $$ColorOverridesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get systemId => $composableBuilder(
    column: $table.systemId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get code => $composableBuilder(
    column: $table.code,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get hex => $composableBuilder(
    column: $table.hex,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ColorOverridesTableOrderingComposer
    extends Composer<_$AppDatabase, $ColorOverridesTable> {
  $$ColorOverridesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get systemId => $composableBuilder(
    column: $table.systemId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get code => $composableBuilder(
    column: $table.code,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get hex => $composableBuilder(
    column: $table.hex,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ColorOverridesTableAnnotationComposer
    extends Composer<_$AppDatabase, $ColorOverridesTable> {
  $$ColorOverridesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get systemId =>
      $composableBuilder(column: $table.systemId, builder: (column) => column);

  GeneratedColumn<String> get code =>
      $composableBuilder(column: $table.code, builder: (column) => column);

  GeneratedColumn<String> get hex =>
      $composableBuilder(column: $table.hex, builder: (column) => column);

  GeneratedColumn<String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => column);
}

class $$ColorOverridesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ColorOverridesTable,
          ColorOverrideRow,
          $$ColorOverridesTableFilterComposer,
          $$ColorOverridesTableOrderingComposer,
          $$ColorOverridesTableAnnotationComposer,
          $$ColorOverridesTableCreateCompanionBuilder,
          $$ColorOverridesTableUpdateCompanionBuilder,
          (
            ColorOverrideRow,
            BaseReferences<
              _$AppDatabase,
              $ColorOverridesTable,
              ColorOverrideRow
            >,
          ),
          ColorOverrideRow,
          PrefetchHooks Function()
        > {
  $$ColorOverridesTableTableManager(
    _$AppDatabase db,
    $ColorOverridesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ColorOverridesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ColorOverridesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ColorOverridesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> systemId = const Value.absent(),
                Value<String> code = const Value.absent(),
                Value<String> hex = const Value.absent(),
                Value<String> source = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ColorOverridesCompanion(
                systemId: systemId,
                code: code,
                hex: hex,
                source: source,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String systemId,
                required String code,
                required String hex,
                required String source,
                Value<int> rowid = const Value.absent(),
              }) => ColorOverridesCompanion.insert(
                systemId: systemId,
                code: code,
                hex: hex,
                source: source,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ColorOverridesTable, ColorOverrideRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $ColorOverridesTable,
                    ColorOverrideRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ColorOverridesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ColorOverridesTable,
      ColorOverrideRow,
      $$ColorOverridesTableFilterComposer,
      $$ColorOverridesTableOrderingComposer,
      $$ColorOverridesTableAnnotationComposer,
      $$ColorOverridesTableCreateCompanionBuilder,
      $$ColorOverridesTableUpdateCompanionBuilder,
      (
        ColorOverrideRow,
        BaseReferences<_$AppDatabase, $ColorOverridesTable, ColorOverrideRow>,
      ),
      ColorOverrideRow,
      PrefetchHooks Function()
    >;
typedef $$SwatchesTableCreateCompanionBuilder = SwatchesCompanion Function({
  Value<int> id,
  required String name,
  required DateTime createdAt,
  required DateTime updatedAt,
  required String systemId,
  required SwatchSource source,
  Value<HarmonyType?> harmonyType,
  Value<String?> thumbnail,
});
typedef $$SwatchesTableUpdateCompanionBuilder = SwatchesCompanion Function({
  Value<int> id,
  Value<String> name,
  Value<DateTime> createdAt,
  Value<DateTime> updatedAt,
  Value<String> systemId,
  Value<SwatchSource> source,
  Value<HarmonyType?> harmonyType,
  Value<String?> thumbnail,
});

class $$SwatchesTableFilterComposer
    extends Composer<_$AppDatabase, $SwatchesTable> {
  $$SwatchesTableFilterComposer({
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

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get systemId => $composableBuilder(
    column: $table.systemId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<SwatchSource, SwatchSource, String>
  get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnWithTypeConverterFilters<HarmonyType?, HarmonyType, String>
  get harmonyType => $composableBuilder(
    column: $table.harmonyType,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<String> get thumbnail => $composableBuilder(
    column: $table.thumbnail,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SwatchesTableOrderingComposer
    extends Composer<_$AppDatabase, $SwatchesTable> {
  $$SwatchesTableOrderingComposer({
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

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get systemId => $composableBuilder(
    column: $table.systemId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get harmonyType => $composableBuilder(
    column: $table.harmonyType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get thumbnail => $composableBuilder(
    column: $table.thumbnail,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SwatchesTableAnnotationComposer
    extends Composer<_$AppDatabase, $SwatchesTable> {
  $$SwatchesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<String> get systemId =>
      $composableBuilder(column: $table.systemId, builder: (column) => column);

  GeneratedColumnWithTypeConverter<SwatchSource, String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => column);

  GeneratedColumnWithTypeConverter<HarmonyType?, String> get harmonyType =>
      $composableBuilder(
        column: $table.harmonyType,
        builder: (column) => column,
      );

  GeneratedColumn<String> get thumbnail =>
      $composableBuilder(column: $table.thumbnail, builder: (column) => column);
}

class $$SwatchesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SwatchesTable,
          SwatchRow,
          $$SwatchesTableFilterComposer,
          $$SwatchesTableOrderingComposer,
          $$SwatchesTableAnnotationComposer,
          $$SwatchesTableCreateCompanionBuilder,
          $$SwatchesTableUpdateCompanionBuilder,
          (SwatchRow, BaseReferences<_$AppDatabase, $SwatchesTable, SwatchRow>),
          SwatchRow,
          PrefetchHooks Function()
        > {
  $$SwatchesTableTableManager(_$AppDatabase db, $SwatchesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SwatchesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SwatchesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SwatchesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<String> systemId = const Value.absent(),
                Value<SwatchSource> source = const Value.absent(),
                Value<HarmonyType?> harmonyType = const Value.absent(),
                Value<String?> thumbnail = const Value.absent(),
              }) => SwatchesCompanion(
                id: id,
                name: name,
                createdAt: createdAt,
                updatedAt: updatedAt,
                systemId: systemId,
                source: source,
                harmonyType: harmonyType,
                thumbnail: thumbnail,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String name,
                required DateTime createdAt,
                required DateTime updatedAt,
                required String systemId,
                required SwatchSource source,
                Value<HarmonyType?> harmonyType = const Value.absent(),
                Value<String?> thumbnail = const Value.absent(),
              }) => SwatchesCompanion.insert(
                id: id,
                name: name,
                createdAt: createdAt,
                updatedAt: updatedAt,
                systemId: systemId,
                source: source,
                harmonyType: harmonyType,
                thumbnail: thumbnail,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SwatchesTable, SwatchRow>(table),
                  BaseReferences<_$AppDatabase, $SwatchesTable, SwatchRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SwatchesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SwatchesTable,
      SwatchRow,
      $$SwatchesTableFilterComposer,
      $$SwatchesTableOrderingComposer,
      $$SwatchesTableAnnotationComposer,
      $$SwatchesTableCreateCompanionBuilder,
      $$SwatchesTableUpdateCompanionBuilder,
      (SwatchRow, BaseReferences<_$AppDatabase, $SwatchesTable, SwatchRow>),
      SwatchRow,
      PrefetchHooks Function()
    >;
typedef $$SwatchEntriesTableCreateCompanionBuilder =
    SwatchEntriesCompanion Function({
      required int swatchId,
      required int position,
      required String code,
      required String name,
      required String hex,
      Value<String?> originalHex,
      Value<String?> note,
      required String candidates,
      Value<int> rowid,
    });
typedef $$SwatchEntriesTableUpdateCompanionBuilder =
    SwatchEntriesCompanion Function({
      Value<int> swatchId,
      Value<int> position,
      Value<String> code,
      Value<String> name,
      Value<String> hex,
      Value<String?> originalHex,
      Value<String?> note,
      Value<String> candidates,
      Value<int> rowid,
    });

class $$SwatchEntriesTableFilterComposer
    extends Composer<_$AppDatabase, $SwatchEntriesTable> {
  $$SwatchEntriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get swatchId => $composableBuilder(
    column: $table.swatchId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get position => $composableBuilder(
    column: $table.position,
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

  ColumnFilters<String> get hex => $composableBuilder(
    column: $table.hex,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get originalHex => $composableBuilder(
    column: $table.originalHex,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get candidates => $composableBuilder(
    column: $table.candidates,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SwatchEntriesTableOrderingComposer
    extends Composer<_$AppDatabase, $SwatchEntriesTable> {
  $$SwatchEntriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get swatchId => $composableBuilder(
    column: $table.swatchId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get position => $composableBuilder(
    column: $table.position,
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

  ColumnOrderings<String> get hex => $composableBuilder(
    column: $table.hex,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get originalHex => $composableBuilder(
    column: $table.originalHex,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get candidates => $composableBuilder(
    column: $table.candidates,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SwatchEntriesTableAnnotationComposer
    extends Composer<_$AppDatabase, $SwatchEntriesTable> {
  $$SwatchEntriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get swatchId =>
      $composableBuilder(column: $table.swatchId, builder: (column) => column);

  GeneratedColumn<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => column);

  GeneratedColumn<String> get code =>
      $composableBuilder(column: $table.code, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get hex =>
      $composableBuilder(column: $table.hex, builder: (column) => column);

  GeneratedColumn<String> get originalHex => $composableBuilder(
    column: $table.originalHex,
    builder: (column) => column,
  );

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);

  GeneratedColumn<String> get candidates => $composableBuilder(
    column: $table.candidates,
    builder: (column) => column,
  );
}

class $$SwatchEntriesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SwatchEntriesTable,
          SwatchEntryRow,
          $$SwatchEntriesTableFilterComposer,
          $$SwatchEntriesTableOrderingComposer,
          $$SwatchEntriesTableAnnotationComposer,
          $$SwatchEntriesTableCreateCompanionBuilder,
          $$SwatchEntriesTableUpdateCompanionBuilder,
          (
            SwatchEntryRow,
            BaseReferences<_$AppDatabase, $SwatchEntriesTable, SwatchEntryRow>,
          ),
          SwatchEntryRow,
          PrefetchHooks Function()
        > {
  $$SwatchEntriesTableTableManager(_$AppDatabase db, $SwatchEntriesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SwatchEntriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SwatchEntriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SwatchEntriesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> swatchId = const Value.absent(),
                Value<int> position = const Value.absent(),
                Value<String> code = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> hex = const Value.absent(),
                Value<String?> originalHex = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<String> candidates = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SwatchEntriesCompanion(
                swatchId: swatchId,
                position: position,
                code: code,
                name: name,
                hex: hex,
                originalHex: originalHex,
                note: note,
                candidates: candidates,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required int swatchId,
                required int position,
                required String code,
                required String name,
                required String hex,
                Value<String?> originalHex = const Value.absent(),
                Value<String?> note = const Value.absent(),
                required String candidates,
                Value<int> rowid = const Value.absent(),
              }) => SwatchEntriesCompanion.insert(
                swatchId: swatchId,
                position: position,
                code: code,
                name: name,
                hex: hex,
                originalHex: originalHex,
                note: note,
                candidates: candidates,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SwatchEntriesTable, SwatchEntryRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $SwatchEntriesTable,
                    SwatchEntryRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SwatchEntriesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SwatchEntriesTable,
      SwatchEntryRow,
      $$SwatchEntriesTableFilterComposer,
      $$SwatchEntriesTableOrderingComposer,
      $$SwatchEntriesTableAnnotationComposer,
      $$SwatchEntriesTableCreateCompanionBuilder,
      $$SwatchEntriesTableUpdateCompanionBuilder,
      (
        SwatchEntryRow,
        BaseReferences<_$AppDatabase, $SwatchEntriesTable, SwatchEntryRow>,
      ),
      SwatchEntryRow,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$AppSettingsTableTableManager get appSettings =>
      $$AppSettingsTableTableManager(_db, _db.appSettings);
  $$CollectionsTableTableManager get collections =>
      $$CollectionsTableTableManager(_db, _db.collections);
  $$CollectionChangesTableTableManager get collectionChanges =>
      $$CollectionChangesTableTableManager(_db, _db.collectionChanges);
  $$ColorOverridesTableTableManager get colorOverrides =>
      $$ColorOverridesTableTableManager(_db, _db.colorOverrides);
  $$SwatchesTableTableManager get swatches =>
      $$SwatchesTableTableManager(_db, _db.swatches);
  $$SwatchEntriesTableTableManager get swatchEntries =>
      $$SwatchEntriesTableTableManager(_db, _db.swatchEntries);
}
