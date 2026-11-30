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
  @override
  List<GeneratedColumn> get $columns => [
    id,
    activeSystemId,
    wheelModel,
    hapticsEnabled,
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
    );
  }

  @override
  $AppSettingsTable createAlias(String alias) {
    return $AppSettingsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<WheelModel, String, String> $converterwheelModel =
      const EnumNameConverter<WheelModel>(WheelModel.values);
}

class AppSettingsRow extends DataClass implements Insertable<AppSettingsRow> {
  final int id;

  /// The system whose collection is active, or null before onboarding.
  final String? activeSystemId;

  /// The hue wheel the colour wheel and harmonies use. Added in v2.
  final WheelModel wheelModel;

  /// Whether the wheel plays haptic ticks. Added in v3.
  final bool hapticsEnabled;
  const AppSettingsRow({
    required this.id,
    this.activeSystemId,
    required this.wheelModel,
    required this.hapticsEnabled,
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
    };
  }

  AppSettingsRow copyWith({
    int? id,
    Value<String?> activeSystemId = const Value.absent(),
    WheelModel? wheelModel,
    bool? hapticsEnabled,
  }) => AppSettingsRow(
    id: id ?? this.id,
    activeSystemId: activeSystemId.present
        ? activeSystemId.value
        : this.activeSystemId,
    wheelModel: wheelModel ?? this.wheelModel,
    hapticsEnabled: hapticsEnabled ?? this.hapticsEnabled,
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
    );
  }

  @override
  String toString() {
    return (StringBuffer('AppSettingsRow(')
          ..write('id: $id, ')
          ..write('activeSystemId: $activeSystemId, ')
          ..write('wheelModel: $wheelModel, ')
          ..write('hapticsEnabled: $hapticsEnabled')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, activeSystemId, wheelModel, hapticsEnabled);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AppSettingsRow &&
          other.id == this.id &&
          other.activeSystemId == this.activeSystemId &&
          other.wheelModel == this.wheelModel &&
          other.hapticsEnabled == this.hapticsEnabled);
}

class AppSettingsCompanion extends UpdateCompanion<AppSettingsRow> {
  final Value<int> id;
  final Value<String?> activeSystemId;
  final Value<WheelModel> wheelModel;
  final Value<bool> hapticsEnabled;
  const AppSettingsCompanion({
    this.id = const Value.absent(),
    this.activeSystemId = const Value.absent(),
    this.wheelModel = const Value.absent(),
    this.hapticsEnabled = const Value.absent(),
  });
  AppSettingsCompanion.insert({
    this.id = const Value.absent(),
    this.activeSystemId = const Value.absent(),
    this.wheelModel = const Value.absent(),
    this.hapticsEnabled = const Value.absent(),
  });
  static Insertable<AppSettingsRow> custom({
    Expression<int>? id,
    Expression<String>? activeSystemId,
    Expression<String>? wheelModel,
    Expression<bool>? hapticsEnabled,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (activeSystemId != null) 'active_system_id': activeSystemId,
      if (wheelModel != null) 'wheel_model': wheelModel,
      if (hapticsEnabled != null) 'haptics_enabled': hapticsEnabled,
    });
  }

  AppSettingsCompanion copyWith({
    Value<int>? id,
    Value<String?>? activeSystemId,
    Value<WheelModel>? wheelModel,
    Value<bool>? hapticsEnabled,
  }) {
    return AppSettingsCompanion(
      id: id ?? this.id,
      activeSystemId: activeSystemId ?? this.activeSystemId,
      wheelModel: wheelModel ?? this.wheelModel,
      hapticsEnabled: hapticsEnabled ?? this.hapticsEnabled,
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
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AppSettingsCompanion(')
          ..write('id: $id, ')
          ..write('activeSystemId: $activeSystemId, ')
          ..write('wheelModel: $wheelModel, ')
          ..write('hapticsEnabled: $hapticsEnabled')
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

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $AppSettingsTable appSettings = $AppSettingsTable(this);
  late final $CollectionsTable collections = $CollectionsTable(this);
  late final $CollectionChangesTable collectionChanges =
      $CollectionChangesTable(this);
  late final $ColorOverridesTable colorOverrides = $ColorOverridesTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    appSettings,
    collections,
    collectionChanges,
    colorOverrides,
  ];
}

typedef $$AppSettingsTableCreateCompanionBuilder =
    AppSettingsCompanion Function({
      Value<int> id,
      Value<String?> activeSystemId,
      Value<WheelModel> wheelModel,
      Value<bool> hapticsEnabled,
    });
typedef $$AppSettingsTableUpdateCompanionBuilder =
    AppSettingsCompanion Function({
      Value<int> id,
      Value<String?> activeSystemId,
      Value<WheelModel> wheelModel,
      Value<bool> hapticsEnabled,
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
              }) => AppSettingsCompanion(
                id: id,
                activeSystemId: activeSystemId,
                wheelModel: wheelModel,
                hapticsEnabled: hapticsEnabled,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String?> activeSystemId = const Value.absent(),
                Value<WheelModel> wheelModel = const Value.absent(),
                Value<bool> hapticsEnabled = const Value.absent(),
              }) => AppSettingsCompanion.insert(
                id: id,
                activeSystemId: activeSystemId,
                wheelModel: wheelModel,
                hapticsEnabled: hapticsEnabled,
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
}
