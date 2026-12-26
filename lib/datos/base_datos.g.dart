// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'base_datos.dart';

// ignore_for_file: type=lint
class $AsignaturasTable extends Asignaturas
    with TableInfo<$AsignaturasTable, FilaAsignatura> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AsignaturasTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _actualizadoEnMeta = const VerificationMeta(
    'actualizadoEn',
  );
  @override
  late final GeneratedColumn<DateTime> actualizadoEn =
      GeneratedColumn<DateTime>(
        'actualizado_en',
        aliasedName,
        false,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
        defaultValue: currentDateAndTime,
      );
  static const VerificationMeta _borradoMeta = const VerificationMeta(
    'borrado',
  );
  @override
  late final GeneratedColumn<bool> borrado = GeneratedColumn<bool>(
    'borrado',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("borrado" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _nombreMeta = const VerificationMeta('nombre');
  @override
  late final GeneratedColumn<String> nombre = GeneratedColumn<String>(
    'nombre',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _colorIdMeta = const VerificationMeta(
    'colorId',
  );
  @override
  late final GeneratedColumn<String> colorId = GeneratedColumn<String>(
    'color_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _ordenMeta = const VerificationMeta('orden');
  @override
  late final GeneratedColumn<int> orden = GeneratedColumn<int>(
    'orden',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    actualizadoEn,
    borrado,
    nombre,
    colorId,
    orden,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'asignaturas';
  @override
  VerificationContext validateIntegrity(
    Insertable<FilaAsignatura> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('actualizado_en')) {
      context.handle(
        _actualizadoEnMeta,
        actualizadoEn.isAcceptableOrUnknown(
          data['actualizado_en']!,
          _actualizadoEnMeta,
        ),
      );
    }
    if (data.containsKey('borrado')) {
      context.handle(
        _borradoMeta,
        borrado.isAcceptableOrUnknown(data['borrado']!, _borradoMeta),
      );
    }
    if (data.containsKey('nombre')) {
      context.handle(
        _nombreMeta,
        nombre.isAcceptableOrUnknown(data['nombre']!, _nombreMeta),
      );
    } else if (isInserting) {
      context.missing(_nombreMeta);
    }
    if (data.containsKey('color_id')) {
      context.handle(
        _colorIdMeta,
        colorId.isAcceptableOrUnknown(data['color_id']!, _colorIdMeta),
      );
    } else if (isInserting) {
      context.missing(_colorIdMeta);
    }
    if (data.containsKey('orden')) {
      context.handle(
        _ordenMeta,
        orden.isAcceptableOrUnknown(data['orden']!, _ordenMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  FilaAsignatura map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return FilaAsignatura(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      actualizadoEn: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}actualizado_en'],
      )!,
      borrado: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}borrado'],
      )!,
      nombre: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}nombre'],
      )!,
      colorId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}color_id'],
      )!,
      orden: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}orden'],
      )!,
    );
  }

  @override
  $AsignaturasTable createAlias(String alias) {
    return $AsignaturasTable(attachedDatabase, alias);
  }
}

class FilaAsignatura extends DataClass implements Insertable<FilaAsignatura> {
  final String id;
  final DateTime actualizadoEn;
  final bool borrado;
  final String nombre;

  /// Id de un color de las paletas (p. ej. `tonal:menta`).
  final String colorId;
  final int orden;
  const FilaAsignatura({
    required this.id,
    required this.actualizadoEn,
    required this.borrado,
    required this.nombre,
    required this.colorId,
    required this.orden,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['actualizado_en'] = Variable<DateTime>(actualizadoEn);
    map['borrado'] = Variable<bool>(borrado);
    map['nombre'] = Variable<String>(nombre);
    map['color_id'] = Variable<String>(colorId);
    map['orden'] = Variable<int>(orden);
    return map;
  }

  AsignaturasCompanion toCompanion(bool nullToAbsent) {
    return AsignaturasCompanion(
      id: Value(id),
      actualizadoEn: Value(actualizadoEn),
      borrado: Value(borrado),
      nombre: Value(nombre),
      colorId: Value(colorId),
      orden: Value(orden),
    );
  }

  factory FilaAsignatura.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return FilaAsignatura(
      id: serializer.fromJson<String>(json['id']),
      actualizadoEn: serializer.fromJson<DateTime>(json['actualizadoEn']),
      borrado: serializer.fromJson<bool>(json['borrado']),
      nombre: serializer.fromJson<String>(json['nombre']),
      colorId: serializer.fromJson<String>(json['colorId']),
      orden: serializer.fromJson<int>(json['orden']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'actualizadoEn': serializer.toJson<DateTime>(actualizadoEn),
      'borrado': serializer.toJson<bool>(borrado),
      'nombre': serializer.toJson<String>(nombre),
      'colorId': serializer.toJson<String>(colorId),
      'orden': serializer.toJson<int>(orden),
    };
  }

  FilaAsignatura copyWith({
    String? id,
    DateTime? actualizadoEn,
    bool? borrado,
    String? nombre,
    String? colorId,
    int? orden,
  }) => FilaAsignatura(
    id: id ?? this.id,
    actualizadoEn: actualizadoEn ?? this.actualizadoEn,
    borrado: borrado ?? this.borrado,
    nombre: nombre ?? this.nombre,
    colorId: colorId ?? this.colorId,
    orden: orden ?? this.orden,
  );
  FilaAsignatura copyWithCompanion(AsignaturasCompanion data) {
    return FilaAsignatura(
      id: data.id.present ? data.id.value : this.id,
      actualizadoEn: data.actualizadoEn.present
          ? data.actualizadoEn.value
          : this.actualizadoEn,
      borrado: data.borrado.present ? data.borrado.value : this.borrado,
      nombre: data.nombre.present ? data.nombre.value : this.nombre,
      colorId: data.colorId.present ? data.colorId.value : this.colorId,
      orden: data.orden.present ? data.orden.value : this.orden,
    );
  }

  @override
  String toString() {
    return (StringBuffer('FilaAsignatura(')
          ..write('id: $id, ')
          ..write('actualizadoEn: $actualizadoEn, ')
          ..write('borrado: $borrado, ')
          ..write('nombre: $nombre, ')
          ..write('colorId: $colorId, ')
          ..write('orden: $orden')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, actualizadoEn, borrado, nombre, colorId, orden);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is FilaAsignatura &&
          other.id == this.id &&
          other.actualizadoEn == this.actualizadoEn &&
          other.borrado == this.borrado &&
          other.nombre == this.nombre &&
          other.colorId == this.colorId &&
          other.orden == this.orden);
}

class AsignaturasCompanion extends UpdateCompanion<FilaAsignatura> {
  final Value<String> id;
  final Value<DateTime> actualizadoEn;
  final Value<bool> borrado;
  final Value<String> nombre;
  final Value<String> colorId;
  final Value<int> orden;
  final Value<int> rowid;
  const AsignaturasCompanion({
    this.id = const Value.absent(),
    this.actualizadoEn = const Value.absent(),
    this.borrado = const Value.absent(),
    this.nombre = const Value.absent(),
    this.colorId = const Value.absent(),
    this.orden = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AsignaturasCompanion.insert({
    required String id,
    this.actualizadoEn = const Value.absent(),
    this.borrado = const Value.absent(),
    required String nombre,
    required String colorId,
    this.orden = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       nombre = Value(nombre),
       colorId = Value(colorId);
  static Insertable<FilaAsignatura> custom({
    Expression<String>? id,
    Expression<DateTime>? actualizadoEn,
    Expression<bool>? borrado,
    Expression<String>? nombre,
    Expression<String>? colorId,
    Expression<int>? orden,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (actualizadoEn != null) 'actualizado_en': actualizadoEn,
      if (borrado != null) 'borrado': borrado,
      if (nombre != null) 'nombre': nombre,
      if (colorId != null) 'color_id': colorId,
      if (orden != null) 'orden': orden,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AsignaturasCompanion copyWith({
    Value<String>? id,
    Value<DateTime>? actualizadoEn,
    Value<bool>? borrado,
    Value<String>? nombre,
    Value<String>? colorId,
    Value<int>? orden,
    Value<int>? rowid,
  }) {
    return AsignaturasCompanion(
      id: id ?? this.id,
      actualizadoEn: actualizadoEn ?? this.actualizadoEn,
      borrado: borrado ?? this.borrado,
      nombre: nombre ?? this.nombre,
      colorId: colorId ?? this.colorId,
      orden: orden ?? this.orden,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (actualizadoEn.present) {
      map['actualizado_en'] = Variable<DateTime>(actualizadoEn.value);
    }
    if (borrado.present) {
      map['borrado'] = Variable<bool>(borrado.value);
    }
    if (nombre.present) {
      map['nombre'] = Variable<String>(nombre.value);
    }
    if (colorId.present) {
      map['color_id'] = Variable<String>(colorId.value);
    }
    if (orden.present) {
      map['orden'] = Variable<int>(orden.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AsignaturasCompanion(')
          ..write('id: $id, ')
          ..write('actualizadoEn: $actualizadoEn, ')
          ..write('borrado: $borrado, ')
          ..write('nombre: $nombre, ')
          ..write('colorId: $colorId, ')
          ..write('orden: $orden, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ClasesTable extends Clases with TableInfo<$ClasesTable, FilaClase> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ClasesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _actualizadoEnMeta = const VerificationMeta(
    'actualizadoEn',
  );
  @override
  late final GeneratedColumn<DateTime> actualizadoEn =
      GeneratedColumn<DateTime>(
        'actualizado_en',
        aliasedName,
        false,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
        defaultValue: currentDateAndTime,
      );
  static const VerificationMeta _borradoMeta = const VerificationMeta(
    'borrado',
  );
  @override
  late final GeneratedColumn<bool> borrado = GeneratedColumn<bool>(
    'borrado',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("borrado" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _asignaturaIdMeta = const VerificationMeta(
    'asignaturaId',
  );
  @override
  late final GeneratedColumn<String> asignaturaId = GeneratedColumn<String>(
    'asignatura_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _diaSemanaMeta = const VerificationMeta(
    'diaSemana',
  );
  @override
  late final GeneratedColumn<int> diaSemana = GeneratedColumn<int>(
    'dia_semana',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _franjaMeta = const VerificationMeta('franja');
  @override
  late final GeneratedColumn<int> franja = GeneratedColumn<int>(
    'franja',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _aulaMeta = const VerificationMeta('aula');
  @override
  late final GeneratedColumn<String> aula = GeneratedColumn<String>(
    'aula',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    actualizadoEn,
    borrado,
    asignaturaId,
    diaSemana,
    franja,
    aula,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'clases';
  @override
  VerificationContext validateIntegrity(
    Insertable<FilaClase> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('actualizado_en')) {
      context.handle(
        _actualizadoEnMeta,
        actualizadoEn.isAcceptableOrUnknown(
          data['actualizado_en']!,
          _actualizadoEnMeta,
        ),
      );
    }
    if (data.containsKey('borrado')) {
      context.handle(
        _borradoMeta,
        borrado.isAcceptableOrUnknown(data['borrado']!, _borradoMeta),
      );
    }
    if (data.containsKey('asignatura_id')) {
      context.handle(
        _asignaturaIdMeta,
        asignaturaId.isAcceptableOrUnknown(
          data['asignatura_id']!,
          _asignaturaIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_asignaturaIdMeta);
    }
    if (data.containsKey('dia_semana')) {
      context.handle(
        _diaSemanaMeta,
        diaSemana.isAcceptableOrUnknown(data['dia_semana']!, _diaSemanaMeta),
      );
    } else if (isInserting) {
      context.missing(_diaSemanaMeta);
    }
    if (data.containsKey('franja')) {
      context.handle(
        _franjaMeta,
        franja.isAcceptableOrUnknown(data['franja']!, _franjaMeta),
      );
    } else if (isInserting) {
      context.missing(_franjaMeta);
    }
    if (data.containsKey('aula')) {
      context.handle(
        _aulaMeta,
        aula.isAcceptableOrUnknown(data['aula']!, _aulaMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  FilaClase map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return FilaClase(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      actualizadoEn: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}actualizado_en'],
      )!,
      borrado: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}borrado'],
      )!,
      asignaturaId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}asignatura_id'],
      )!,
      diaSemana: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}dia_semana'],
      )!,
      franja: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}franja'],
      )!,
      aula: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}aula'],
      ),
    );
  }

  @override
  $ClasesTable createAlias(String alias) {
    return $ClasesTable(attachedDatabase, alias);
  }
}

class FilaClase extends DataClass implements Insertable<FilaClase> {
  final String id;
  final DateTime actualizadoEn;
  final bool borrado;
  final String asignaturaId;

  /// 1 = lunes … 7 = domingo.
  final int diaSemana;

  /// 0 = primera clase del día.
  final int franja;
  final String? aula;
  const FilaClase({
    required this.id,
    required this.actualizadoEn,
    required this.borrado,
    required this.asignaturaId,
    required this.diaSemana,
    required this.franja,
    this.aula,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['actualizado_en'] = Variable<DateTime>(actualizadoEn);
    map['borrado'] = Variable<bool>(borrado);
    map['asignatura_id'] = Variable<String>(asignaturaId);
    map['dia_semana'] = Variable<int>(diaSemana);
    map['franja'] = Variable<int>(franja);
    if (!nullToAbsent || aula != null) {
      map['aula'] = Variable<String>(aula);
    }
    return map;
  }

  ClasesCompanion toCompanion(bool nullToAbsent) {
    return ClasesCompanion(
      id: Value(id),
      actualizadoEn: Value(actualizadoEn),
      borrado: Value(borrado),
      asignaturaId: Value(asignaturaId),
      diaSemana: Value(diaSemana),
      franja: Value(franja),
      aula: aula == null && nullToAbsent ? const Value.absent() : Value(aula),
    );
  }

  factory FilaClase.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return FilaClase(
      id: serializer.fromJson<String>(json['id']),
      actualizadoEn: serializer.fromJson<DateTime>(json['actualizadoEn']),
      borrado: serializer.fromJson<bool>(json['borrado']),
      asignaturaId: serializer.fromJson<String>(json['asignaturaId']),
      diaSemana: serializer.fromJson<int>(json['diaSemana']),
      franja: serializer.fromJson<int>(json['franja']),
      aula: serializer.fromJson<String?>(json['aula']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'actualizadoEn': serializer.toJson<DateTime>(actualizadoEn),
      'borrado': serializer.toJson<bool>(borrado),
      'asignaturaId': serializer.toJson<String>(asignaturaId),
      'diaSemana': serializer.toJson<int>(diaSemana),
      'franja': serializer.toJson<int>(franja),
      'aula': serializer.toJson<String?>(aula),
    };
  }

  FilaClase copyWith({
    String? id,
    DateTime? actualizadoEn,
    bool? borrado,
    String? asignaturaId,
    int? diaSemana,
    int? franja,
    Value<String?> aula = const Value.absent(),
  }) => FilaClase(
    id: id ?? this.id,
    actualizadoEn: actualizadoEn ?? this.actualizadoEn,
    borrado: borrado ?? this.borrado,
    asignaturaId: asignaturaId ?? this.asignaturaId,
    diaSemana: diaSemana ?? this.diaSemana,
    franja: franja ?? this.franja,
    aula: aula.present ? aula.value : this.aula,
  );
  FilaClase copyWithCompanion(ClasesCompanion data) {
    return FilaClase(
      id: data.id.present ? data.id.value : this.id,
      actualizadoEn: data.actualizadoEn.present
          ? data.actualizadoEn.value
          : this.actualizadoEn,
      borrado: data.borrado.present ? data.borrado.value : this.borrado,
      asignaturaId: data.asignaturaId.present
          ? data.asignaturaId.value
          : this.asignaturaId,
      diaSemana: data.diaSemana.present ? data.diaSemana.value : this.diaSemana,
      franja: data.franja.present ? data.franja.value : this.franja,
      aula: data.aula.present ? data.aula.value : this.aula,
    );
  }

  @override
  String toString() {
    return (StringBuffer('FilaClase(')
          ..write('id: $id, ')
          ..write('actualizadoEn: $actualizadoEn, ')
          ..write('borrado: $borrado, ')
          ..write('asignaturaId: $asignaturaId, ')
          ..write('diaSemana: $diaSemana, ')
          ..write('franja: $franja, ')
          ..write('aula: $aula')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    actualizadoEn,
    borrado,
    asignaturaId,
    diaSemana,
    franja,
    aula,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is FilaClase &&
          other.id == this.id &&
          other.actualizadoEn == this.actualizadoEn &&
          other.borrado == this.borrado &&
          other.asignaturaId == this.asignaturaId &&
          other.diaSemana == this.diaSemana &&
          other.franja == this.franja &&
          other.aula == this.aula);
}

class ClasesCompanion extends UpdateCompanion<FilaClase> {
  final Value<String> id;
  final Value<DateTime> actualizadoEn;
  final Value<bool> borrado;
  final Value<String> asignaturaId;
  final Value<int> diaSemana;
  final Value<int> franja;
  final Value<String?> aula;
  final Value<int> rowid;
  const ClasesCompanion({
    this.id = const Value.absent(),
    this.actualizadoEn = const Value.absent(),
    this.borrado = const Value.absent(),
    this.asignaturaId = const Value.absent(),
    this.diaSemana = const Value.absent(),
    this.franja = const Value.absent(),
    this.aula = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ClasesCompanion.insert({
    required String id,
    this.actualizadoEn = const Value.absent(),
    this.borrado = const Value.absent(),
    required String asignaturaId,
    required int diaSemana,
    required int franja,
    this.aula = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       asignaturaId = Value(asignaturaId),
       diaSemana = Value(diaSemana),
       franja = Value(franja);
  static Insertable<FilaClase> custom({
    Expression<String>? id,
    Expression<DateTime>? actualizadoEn,
    Expression<bool>? borrado,
    Expression<String>? asignaturaId,
    Expression<int>? diaSemana,
    Expression<int>? franja,
    Expression<String>? aula,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (actualizadoEn != null) 'actualizado_en': actualizadoEn,
      if (borrado != null) 'borrado': borrado,
      if (asignaturaId != null) 'asignatura_id': asignaturaId,
      if (diaSemana != null) 'dia_semana': diaSemana,
      if (franja != null) 'franja': franja,
      if (aula != null) 'aula': aula,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ClasesCompanion copyWith({
    Value<String>? id,
    Value<DateTime>? actualizadoEn,
    Value<bool>? borrado,
    Value<String>? asignaturaId,
    Value<int>? diaSemana,
    Value<int>? franja,
    Value<String?>? aula,
    Value<int>? rowid,
  }) {
    return ClasesCompanion(
      id: id ?? this.id,
      actualizadoEn: actualizadoEn ?? this.actualizadoEn,
      borrado: borrado ?? this.borrado,
      asignaturaId: asignaturaId ?? this.asignaturaId,
      diaSemana: diaSemana ?? this.diaSemana,
      franja: franja ?? this.franja,
      aula: aula ?? this.aula,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (actualizadoEn.present) {
      map['actualizado_en'] = Variable<DateTime>(actualizadoEn.value);
    }
    if (borrado.present) {
      map['borrado'] = Variable<bool>(borrado.value);
    }
    if (asignaturaId.present) {
      map['asignatura_id'] = Variable<String>(asignaturaId.value);
    }
    if (diaSemana.present) {
      map['dia_semana'] = Variable<int>(diaSemana.value);
    }
    if (franja.present) {
      map['franja'] = Variable<int>(franja.value);
    }
    if (aula.present) {
      map['aula'] = Variable<String>(aula.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ClasesCompanion(')
          ..write('id: $id, ')
          ..write('actualizadoEn: $actualizadoEn, ')
          ..write('borrado: $borrado, ')
          ..write('asignaturaId: $asignaturaId, ')
          ..write('diaSemana: $diaSemana, ')
          ..write('franja: $franja, ')
          ..write('aula: $aula, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $TareasTable extends Tareas with TableInfo<$TareasTable, FilaTarea> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TareasTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _actualizadoEnMeta = const VerificationMeta(
    'actualizadoEn',
  );
  @override
  late final GeneratedColumn<DateTime> actualizadoEn =
      GeneratedColumn<DateTime>(
        'actualizado_en',
        aliasedName,
        false,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
        defaultValue: currentDateAndTime,
      );
  static const VerificationMeta _borradoMeta = const VerificationMeta(
    'borrado',
  );
  @override
  late final GeneratedColumn<bool> borrado = GeneratedColumn<bool>(
    'borrado',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("borrado" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _asignaturaIdMeta = const VerificationMeta(
    'asignaturaId',
  );
  @override
  late final GeneratedColumn<String> asignaturaId = GeneratedColumn<String>(
    'asignatura_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _tipoMeta = const VerificationMeta('tipo');
  @override
  late final GeneratedColumn<String> tipo = GeneratedColumn<String>(
    'tipo',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _tituloMeta = const VerificationMeta('titulo');
  @override
  late final GeneratedColumn<String> titulo = GeneratedColumn<String>(
    'titulo',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _detalleMeta = const VerificationMeta(
    'detalle',
  );
  @override
  late final GeneratedColumn<String> detalle = GeneratedColumn<String>(
    'detalle',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _fechaMeta = const VerificationMeta('fecha');
  @override
  late final GeneratedColumn<DateTime> fecha = GeneratedColumn<DateTime>(
    'fecha',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _hechaMeta = const VerificationMeta('hecha');
  @override
  late final GeneratedColumn<bool> hecha = GeneratedColumn<bool>(
    'hecha',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("hecha" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _origenMeta = const VerificationMeta('origen');
  @override
  late final GeneratedColumn<String> origen = GeneratedColumn<String>(
    'origen',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('manual'),
  );
  static const VerificationMeta _creadoEnMeta = const VerificationMeta(
    'creadoEn',
  );
  @override
  late final GeneratedColumn<DateTime> creadoEn = GeneratedColumn<DateTime>(
    'creado_en',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  static const VerificationMeta _pasosMeta = const VerificationMeta('pasos');
  @override
  late final GeneratedColumn<String> pasos = GeneratedColumn<String>(
    'pasos',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('[]'),
  );
  static const VerificationMeta _sensacionMeta = const VerificationMeta(
    'sensacion',
  );
  @override
  late final GeneratedColumn<int> sensacion = GeneratedColumn<int>(
    'sensacion',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _notaEsperadaMeta = const VerificationMeta(
    'notaEsperada',
  );
  @override
  late final GeneratedColumn<double> notaEsperada = GeneratedColumn<double>(
    'nota_esperada',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _notaRealMeta = const VerificationMeta(
    'notaReal',
  );
  @override
  late final GeneratedColumn<double> notaReal = GeneratedColumn<double>(
    'nota_real',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    actualizadoEn,
    borrado,
    asignaturaId,
    tipo,
    titulo,
    detalle,
    fecha,
    hecha,
    origen,
    creadoEn,
    pasos,
    sensacion,
    notaEsperada,
    notaReal,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'tareas';
  @override
  VerificationContext validateIntegrity(
    Insertable<FilaTarea> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('actualizado_en')) {
      context.handle(
        _actualizadoEnMeta,
        actualizadoEn.isAcceptableOrUnknown(
          data['actualizado_en']!,
          _actualizadoEnMeta,
        ),
      );
    }
    if (data.containsKey('borrado')) {
      context.handle(
        _borradoMeta,
        borrado.isAcceptableOrUnknown(data['borrado']!, _borradoMeta),
      );
    }
    if (data.containsKey('asignatura_id')) {
      context.handle(
        _asignaturaIdMeta,
        asignaturaId.isAcceptableOrUnknown(
          data['asignatura_id']!,
          _asignaturaIdMeta,
        ),
      );
    }
    if (data.containsKey('tipo')) {
      context.handle(
        _tipoMeta,
        tipo.isAcceptableOrUnknown(data['tipo']!, _tipoMeta),
      );
    } else if (isInserting) {
      context.missing(_tipoMeta);
    }
    if (data.containsKey('titulo')) {
      context.handle(
        _tituloMeta,
        titulo.isAcceptableOrUnknown(data['titulo']!, _tituloMeta),
      );
    } else if (isInserting) {
      context.missing(_tituloMeta);
    }
    if (data.containsKey('detalle')) {
      context.handle(
        _detalleMeta,
        detalle.isAcceptableOrUnknown(data['detalle']!, _detalleMeta),
      );
    }
    if (data.containsKey('fecha')) {
      context.handle(
        _fechaMeta,
        fecha.isAcceptableOrUnknown(data['fecha']!, _fechaMeta),
      );
    }
    if (data.containsKey('hecha')) {
      context.handle(
        _hechaMeta,
        hecha.isAcceptableOrUnknown(data['hecha']!, _hechaMeta),
      );
    }
    if (data.containsKey('origen')) {
      context.handle(
        _origenMeta,
        origen.isAcceptableOrUnknown(data['origen']!, _origenMeta),
      );
    }
    if (data.containsKey('creado_en')) {
      context.handle(
        _creadoEnMeta,
        creadoEn.isAcceptableOrUnknown(data['creado_en']!, _creadoEnMeta),
      );
    }
    if (data.containsKey('pasos')) {
      context.handle(
        _pasosMeta,
        pasos.isAcceptableOrUnknown(data['pasos']!, _pasosMeta),
      );
    }
    if (data.containsKey('sensacion')) {
      context.handle(
        _sensacionMeta,
        sensacion.isAcceptableOrUnknown(data['sensacion']!, _sensacionMeta),
      );
    }
    if (data.containsKey('nota_esperada')) {
      context.handle(
        _notaEsperadaMeta,
        notaEsperada.isAcceptableOrUnknown(
          data['nota_esperada']!,
          _notaEsperadaMeta,
        ),
      );
    }
    if (data.containsKey('nota_real')) {
      context.handle(
        _notaRealMeta,
        notaReal.isAcceptableOrUnknown(data['nota_real']!, _notaRealMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  FilaTarea map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return FilaTarea(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      actualizadoEn: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}actualizado_en'],
      )!,
      borrado: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}borrado'],
      )!,
      asignaturaId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}asignatura_id'],
      ),
      tipo: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tipo'],
      )!,
      titulo: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}titulo'],
      )!,
      detalle: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}detalle'],
      ),
      fecha: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}fecha'],
      ),
      hecha: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}hecha'],
      )!,
      origen: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}origen'],
      )!,
      creadoEn: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}creado_en'],
      )!,
      pasos: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}pasos'],
      )!,
      sensacion: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sensacion'],
      ),
      notaEsperada: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}nota_esperada'],
      ),
      notaReal: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}nota_real'],
      ),
    );
  }

  @override
  $TareasTable createAlias(String alias) {
    return $TareasTable(attachedDatabase, alias);
  }
}

class FilaTarea extends DataClass implements Insertable<FilaTarea> {
  final String id;
  final DateTime actualizadoEn;
  final bool borrado;
  final String? asignaturaId;

  /// examen, entrega, tarea, estudio u otro.
  final String tipo;
  final String titulo;
  final String? detalle;
  final DateTime? fecha;
  final bool hecha;

  /// manual o whatsapp.
  final String origen;
  final DateTime creadoEn;

  /// Subtareas en JSON: [{"texto": "Buscar información", "hecho": true}, …].
  final String pasos;

  /// Tras un examen: qué tal te ha salido (1 = fatal … 5 = genial).
  final int? sensacion;

  /// La nota que crees que vas a sacar, y la que has sacado de verdad.
  final double? notaEsperada;
  final double? notaReal;
  const FilaTarea({
    required this.id,
    required this.actualizadoEn,
    required this.borrado,
    this.asignaturaId,
    required this.tipo,
    required this.titulo,
    this.detalle,
    this.fecha,
    required this.hecha,
    required this.origen,
    required this.creadoEn,
    required this.pasos,
    this.sensacion,
    this.notaEsperada,
    this.notaReal,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['actualizado_en'] = Variable<DateTime>(actualizadoEn);
    map['borrado'] = Variable<bool>(borrado);
    if (!nullToAbsent || asignaturaId != null) {
      map['asignatura_id'] = Variable<String>(asignaturaId);
    }
    map['tipo'] = Variable<String>(tipo);
    map['titulo'] = Variable<String>(titulo);
    if (!nullToAbsent || detalle != null) {
      map['detalle'] = Variable<String>(detalle);
    }
    if (!nullToAbsent || fecha != null) {
      map['fecha'] = Variable<DateTime>(fecha);
    }
    map['hecha'] = Variable<bool>(hecha);
    map['origen'] = Variable<String>(origen);
    map['creado_en'] = Variable<DateTime>(creadoEn);
    map['pasos'] = Variable<String>(pasos);
    if (!nullToAbsent || sensacion != null) {
      map['sensacion'] = Variable<int>(sensacion);
    }
    if (!nullToAbsent || notaEsperada != null) {
      map['nota_esperada'] = Variable<double>(notaEsperada);
    }
    if (!nullToAbsent || notaReal != null) {
      map['nota_real'] = Variable<double>(notaReal);
    }
    return map;
  }

  TareasCompanion toCompanion(bool nullToAbsent) {
    return TareasCompanion(
      id: Value(id),
      actualizadoEn: Value(actualizadoEn),
      borrado: Value(borrado),
      asignaturaId: asignaturaId == null && nullToAbsent
          ? const Value.absent()
          : Value(asignaturaId),
      tipo: Value(tipo),
      titulo: Value(titulo),
      detalle: detalle == null && nullToAbsent
          ? const Value.absent()
          : Value(detalle),
      fecha: fecha == null && nullToAbsent
          ? const Value.absent()
          : Value(fecha),
      hecha: Value(hecha),
      origen: Value(origen),
      creadoEn: Value(creadoEn),
      pasos: Value(pasos),
      sensacion: sensacion == null && nullToAbsent
          ? const Value.absent()
          : Value(sensacion),
      notaEsperada: notaEsperada == null && nullToAbsent
          ? const Value.absent()
          : Value(notaEsperada),
      notaReal: notaReal == null && nullToAbsent
          ? const Value.absent()
          : Value(notaReal),
    );
  }

  factory FilaTarea.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return FilaTarea(
      id: serializer.fromJson<String>(json['id']),
      actualizadoEn: serializer.fromJson<DateTime>(json['actualizadoEn']),
      borrado: serializer.fromJson<bool>(json['borrado']),
      asignaturaId: serializer.fromJson<String?>(json['asignaturaId']),
      tipo: serializer.fromJson<String>(json['tipo']),
      titulo: serializer.fromJson<String>(json['titulo']),
      detalle: serializer.fromJson<String?>(json['detalle']),
      fecha: serializer.fromJson<DateTime?>(json['fecha']),
      hecha: serializer.fromJson<bool>(json['hecha']),
      origen: serializer.fromJson<String>(json['origen']),
      creadoEn: serializer.fromJson<DateTime>(json['creadoEn']),
      pasos: serializer.fromJson<String>(json['pasos']),
      sensacion: serializer.fromJson<int?>(json['sensacion']),
      notaEsperada: serializer.fromJson<double?>(json['notaEsperada']),
      notaReal: serializer.fromJson<double?>(json['notaReal']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'actualizadoEn': serializer.toJson<DateTime>(actualizadoEn),
      'borrado': serializer.toJson<bool>(borrado),
      'asignaturaId': serializer.toJson<String?>(asignaturaId),
      'tipo': serializer.toJson<String>(tipo),
      'titulo': serializer.toJson<String>(titulo),
      'detalle': serializer.toJson<String?>(detalle),
      'fecha': serializer.toJson<DateTime?>(fecha),
      'hecha': serializer.toJson<bool>(hecha),
      'origen': serializer.toJson<String>(origen),
      'creadoEn': serializer.toJson<DateTime>(creadoEn),
      'pasos': serializer.toJson<String>(pasos),
      'sensacion': serializer.toJson<int?>(sensacion),
      'notaEsperada': serializer.toJson<double?>(notaEsperada),
      'notaReal': serializer.toJson<double?>(notaReal),
    };
  }

  FilaTarea copyWith({
    String? id,
    DateTime? actualizadoEn,
    bool? borrado,
    Value<String?> asignaturaId = const Value.absent(),
    String? tipo,
    String? titulo,
    Value<String?> detalle = const Value.absent(),
    Value<DateTime?> fecha = const Value.absent(),
    bool? hecha,
    String? origen,
    DateTime? creadoEn,
    String? pasos,
    Value<int?> sensacion = const Value.absent(),
    Value<double?> notaEsperada = const Value.absent(),
    Value<double?> notaReal = const Value.absent(),
  }) => FilaTarea(
    id: id ?? this.id,
    actualizadoEn: actualizadoEn ?? this.actualizadoEn,
    borrado: borrado ?? this.borrado,
    asignaturaId: asignaturaId.present ? asignaturaId.value : this.asignaturaId,
    tipo: tipo ?? this.tipo,
    titulo: titulo ?? this.titulo,
    detalle: detalle.present ? detalle.value : this.detalle,
    fecha: fecha.present ? fecha.value : this.fecha,
    hecha: hecha ?? this.hecha,
    origen: origen ?? this.origen,
    creadoEn: creadoEn ?? this.creadoEn,
    pasos: pasos ?? this.pasos,
    sensacion: sensacion.present ? sensacion.value : this.sensacion,
    notaEsperada: notaEsperada.present ? notaEsperada.value : this.notaEsperada,
    notaReal: notaReal.present ? notaReal.value : this.notaReal,
  );
  FilaTarea copyWithCompanion(TareasCompanion data) {
    return FilaTarea(
      id: data.id.present ? data.id.value : this.id,
      actualizadoEn: data.actualizadoEn.present
          ? data.actualizadoEn.value
          : this.actualizadoEn,
      borrado: data.borrado.present ? data.borrado.value : this.borrado,
      asignaturaId: data.asignaturaId.present
          ? data.asignaturaId.value
          : this.asignaturaId,
      tipo: data.tipo.present ? data.tipo.value : this.tipo,
      titulo: data.titulo.present ? data.titulo.value : this.titulo,
      detalle: data.detalle.present ? data.detalle.value : this.detalle,
      fecha: data.fecha.present ? data.fecha.value : this.fecha,
      hecha: data.hecha.present ? data.hecha.value : this.hecha,
      origen: data.origen.present ? data.origen.value : this.origen,
      creadoEn: data.creadoEn.present ? data.creadoEn.value : this.creadoEn,
      pasos: data.pasos.present ? data.pasos.value : this.pasos,
      sensacion: data.sensacion.present ? data.sensacion.value : this.sensacion,
      notaEsperada: data.notaEsperada.present
          ? data.notaEsperada.value
          : this.notaEsperada,
      notaReal: data.notaReal.present ? data.notaReal.value : this.notaReal,
    );
  }

  @override
  String toString() {
    return (StringBuffer('FilaTarea(')
          ..write('id: $id, ')
          ..write('actualizadoEn: $actualizadoEn, ')
          ..write('borrado: $borrado, ')
          ..write('asignaturaId: $asignaturaId, ')
          ..write('tipo: $tipo, ')
          ..write('titulo: $titulo, ')
          ..write('detalle: $detalle, ')
          ..write('fecha: $fecha, ')
          ..write('hecha: $hecha, ')
          ..write('origen: $origen, ')
          ..write('creadoEn: $creadoEn, ')
          ..write('pasos: $pasos, ')
          ..write('sensacion: $sensacion, ')
          ..write('notaEsperada: $notaEsperada, ')
          ..write('notaReal: $notaReal')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    actualizadoEn,
    borrado,
    asignaturaId,
    tipo,
    titulo,
    detalle,
    fecha,
    hecha,
    origen,
    creadoEn,
    pasos,
    sensacion,
    notaEsperada,
    notaReal,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is FilaTarea &&
          other.id == this.id &&
          other.actualizadoEn == this.actualizadoEn &&
          other.borrado == this.borrado &&
          other.asignaturaId == this.asignaturaId &&
          other.tipo == this.tipo &&
          other.titulo == this.titulo &&
          other.detalle == this.detalle &&
          other.fecha == this.fecha &&
          other.hecha == this.hecha &&
          other.origen == this.origen &&
          other.creadoEn == this.creadoEn &&
          other.pasos == this.pasos &&
          other.sensacion == this.sensacion &&
          other.notaEsperada == this.notaEsperada &&
          other.notaReal == this.notaReal);
}

class TareasCompanion extends UpdateCompanion<FilaTarea> {
  final Value<String> id;
  final Value<DateTime> actualizadoEn;
  final Value<bool> borrado;
  final Value<String?> asignaturaId;
  final Value<String> tipo;
  final Value<String> titulo;
  final Value<String?> detalle;
  final Value<DateTime?> fecha;
  final Value<bool> hecha;
  final Value<String> origen;
  final Value<DateTime> creadoEn;
  final Value<String> pasos;
  final Value<int?> sensacion;
  final Value<double?> notaEsperada;
  final Value<double?> notaReal;
  final Value<int> rowid;
  const TareasCompanion({
    this.id = const Value.absent(),
    this.actualizadoEn = const Value.absent(),
    this.borrado = const Value.absent(),
    this.asignaturaId = const Value.absent(),
    this.tipo = const Value.absent(),
    this.titulo = const Value.absent(),
    this.detalle = const Value.absent(),
    this.fecha = const Value.absent(),
    this.hecha = const Value.absent(),
    this.origen = const Value.absent(),
    this.creadoEn = const Value.absent(),
    this.pasos = const Value.absent(),
    this.sensacion = const Value.absent(),
    this.notaEsperada = const Value.absent(),
    this.notaReal = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TareasCompanion.insert({
    required String id,
    this.actualizadoEn = const Value.absent(),
    this.borrado = const Value.absent(),
    this.asignaturaId = const Value.absent(),
    required String tipo,
    required String titulo,
    this.detalle = const Value.absent(),
    this.fecha = const Value.absent(),
    this.hecha = const Value.absent(),
    this.origen = const Value.absent(),
    this.creadoEn = const Value.absent(),
    this.pasos = const Value.absent(),
    this.sensacion = const Value.absent(),
    this.notaEsperada = const Value.absent(),
    this.notaReal = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       tipo = Value(tipo),
       titulo = Value(titulo);
  static Insertable<FilaTarea> custom({
    Expression<String>? id,
    Expression<DateTime>? actualizadoEn,
    Expression<bool>? borrado,
    Expression<String>? asignaturaId,
    Expression<String>? tipo,
    Expression<String>? titulo,
    Expression<String>? detalle,
    Expression<DateTime>? fecha,
    Expression<bool>? hecha,
    Expression<String>? origen,
    Expression<DateTime>? creadoEn,
    Expression<String>? pasos,
    Expression<int>? sensacion,
    Expression<double>? notaEsperada,
    Expression<double>? notaReal,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (actualizadoEn != null) 'actualizado_en': actualizadoEn,
      if (borrado != null) 'borrado': borrado,
      if (asignaturaId != null) 'asignatura_id': asignaturaId,
      if (tipo != null) 'tipo': tipo,
      if (titulo != null) 'titulo': titulo,
      if (detalle != null) 'detalle': detalle,
      if (fecha != null) 'fecha': fecha,
      if (hecha != null) 'hecha': hecha,
      if (origen != null) 'origen': origen,
      if (creadoEn != null) 'creado_en': creadoEn,
      if (pasos != null) 'pasos': pasos,
      if (sensacion != null) 'sensacion': sensacion,
      if (notaEsperada != null) 'nota_esperada': notaEsperada,
      if (notaReal != null) 'nota_real': notaReal,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TareasCompanion copyWith({
    Value<String>? id,
    Value<DateTime>? actualizadoEn,
    Value<bool>? borrado,
    Value<String?>? asignaturaId,
    Value<String>? tipo,
    Value<String>? titulo,
    Value<String?>? detalle,
    Value<DateTime?>? fecha,
    Value<bool>? hecha,
    Value<String>? origen,
    Value<DateTime>? creadoEn,
    Value<String>? pasos,
    Value<int?>? sensacion,
    Value<double?>? notaEsperada,
    Value<double?>? notaReal,
    Value<int>? rowid,
  }) {
    return TareasCompanion(
      id: id ?? this.id,
      actualizadoEn: actualizadoEn ?? this.actualizadoEn,
      borrado: borrado ?? this.borrado,
      asignaturaId: asignaturaId ?? this.asignaturaId,
      tipo: tipo ?? this.tipo,
      titulo: titulo ?? this.titulo,
      detalle: detalle ?? this.detalle,
      fecha: fecha ?? this.fecha,
      hecha: hecha ?? this.hecha,
      origen: origen ?? this.origen,
      creadoEn: creadoEn ?? this.creadoEn,
      pasos: pasos ?? this.pasos,
      sensacion: sensacion ?? this.sensacion,
      notaEsperada: notaEsperada ?? this.notaEsperada,
      notaReal: notaReal ?? this.notaReal,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (actualizadoEn.present) {
      map['actualizado_en'] = Variable<DateTime>(actualizadoEn.value);
    }
    if (borrado.present) {
      map['borrado'] = Variable<bool>(borrado.value);
    }
    if (asignaturaId.present) {
      map['asignatura_id'] = Variable<String>(asignaturaId.value);
    }
    if (tipo.present) {
      map['tipo'] = Variable<String>(tipo.value);
    }
    if (titulo.present) {
      map['titulo'] = Variable<String>(titulo.value);
    }
    if (detalle.present) {
      map['detalle'] = Variable<String>(detalle.value);
    }
    if (fecha.present) {
      map['fecha'] = Variable<DateTime>(fecha.value);
    }
    if (hecha.present) {
      map['hecha'] = Variable<bool>(hecha.value);
    }
    if (origen.present) {
      map['origen'] = Variable<String>(origen.value);
    }
    if (creadoEn.present) {
      map['creado_en'] = Variable<DateTime>(creadoEn.value);
    }
    if (pasos.present) {
      map['pasos'] = Variable<String>(pasos.value);
    }
    if (sensacion.present) {
      map['sensacion'] = Variable<int>(sensacion.value);
    }
    if (notaEsperada.present) {
      map['nota_esperada'] = Variable<double>(notaEsperada.value);
    }
    if (notaReal.present) {
      map['nota_real'] = Variable<double>(notaReal.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TareasCompanion(')
          ..write('id: $id, ')
          ..write('actualizadoEn: $actualizadoEn, ')
          ..write('borrado: $borrado, ')
          ..write('asignaturaId: $asignaturaId, ')
          ..write('tipo: $tipo, ')
          ..write('titulo: $titulo, ')
          ..write('detalle: $detalle, ')
          ..write('fecha: $fecha, ')
          ..write('hecha: $hecha, ')
          ..write('origen: $origen, ')
          ..write('creadoEn: $creadoEn, ')
          ..write('pasos: $pasos, ')
          ..write('sensacion: $sensacion, ')
          ..write('notaEsperada: $notaEsperada, ')
          ..write('notaReal: $notaReal, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $DiasSinClaseTable extends DiasSinClase
    with TableInfo<$DiasSinClaseTable, FilaDiaSinClase> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DiasSinClaseTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _actualizadoEnMeta = const VerificationMeta(
    'actualizadoEn',
  );
  @override
  late final GeneratedColumn<DateTime> actualizadoEn =
      GeneratedColumn<DateTime>(
        'actualizado_en',
        aliasedName,
        false,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
        defaultValue: currentDateAndTime,
      );
  static const VerificationMeta _borradoMeta = const VerificationMeta(
    'borrado',
  );
  @override
  late final GeneratedColumn<bool> borrado = GeneratedColumn<bool>(
    'borrado',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("borrado" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _fechaMeta = const VerificationMeta('fecha');
  @override
  late final GeneratedColumn<DateTime> fecha = GeneratedColumn<DateTime>(
    'fecha',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _motivoMeta = const VerificationMeta('motivo');
  @override
  late final GeneratedColumn<String> motivo = GeneratedColumn<String>(
    'motivo',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    actualizadoEn,
    borrado,
    fecha,
    motivo,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'dias_sin_clase';
  @override
  VerificationContext validateIntegrity(
    Insertable<FilaDiaSinClase> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('actualizado_en')) {
      context.handle(
        _actualizadoEnMeta,
        actualizadoEn.isAcceptableOrUnknown(
          data['actualizado_en']!,
          _actualizadoEnMeta,
        ),
      );
    }
    if (data.containsKey('borrado')) {
      context.handle(
        _borradoMeta,
        borrado.isAcceptableOrUnknown(data['borrado']!, _borradoMeta),
      );
    }
    if (data.containsKey('fecha')) {
      context.handle(
        _fechaMeta,
        fecha.isAcceptableOrUnknown(data['fecha']!, _fechaMeta),
      );
    } else if (isInserting) {
      context.missing(_fechaMeta);
    }
    if (data.containsKey('motivo')) {
      context.handle(
        _motivoMeta,
        motivo.isAcceptableOrUnknown(data['motivo']!, _motivoMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  FilaDiaSinClase map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return FilaDiaSinClase(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      actualizadoEn: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}actualizado_en'],
      )!,
      borrado: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}borrado'],
      )!,
      fecha: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}fecha'],
      )!,
      motivo: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}motivo'],
      ),
    );
  }

  @override
  $DiasSinClaseTable createAlias(String alias) {
    return $DiasSinClaseTable(attachedDatabase, alias);
  }
}

class FilaDiaSinClase extends DataClass implements Insertable<FilaDiaSinClase> {
  final String id;
  final DateTime actualizadoEn;
  final bool borrado;
  final DateTime fecha;
  final String? motivo;
  const FilaDiaSinClase({
    required this.id,
    required this.actualizadoEn,
    required this.borrado,
    required this.fecha,
    this.motivo,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['actualizado_en'] = Variable<DateTime>(actualizadoEn);
    map['borrado'] = Variable<bool>(borrado);
    map['fecha'] = Variable<DateTime>(fecha);
    if (!nullToAbsent || motivo != null) {
      map['motivo'] = Variable<String>(motivo);
    }
    return map;
  }

  DiasSinClaseCompanion toCompanion(bool nullToAbsent) {
    return DiasSinClaseCompanion(
      id: Value(id),
      actualizadoEn: Value(actualizadoEn),
      borrado: Value(borrado),
      fecha: Value(fecha),
      motivo: motivo == null && nullToAbsent
          ? const Value.absent()
          : Value(motivo),
    );
  }

  factory FilaDiaSinClase.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return FilaDiaSinClase(
      id: serializer.fromJson<String>(json['id']),
      actualizadoEn: serializer.fromJson<DateTime>(json['actualizadoEn']),
      borrado: serializer.fromJson<bool>(json['borrado']),
      fecha: serializer.fromJson<DateTime>(json['fecha']),
      motivo: serializer.fromJson<String?>(json['motivo']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'actualizadoEn': serializer.toJson<DateTime>(actualizadoEn),
      'borrado': serializer.toJson<bool>(borrado),
      'fecha': serializer.toJson<DateTime>(fecha),
      'motivo': serializer.toJson<String?>(motivo),
    };
  }

  FilaDiaSinClase copyWith({
    String? id,
    DateTime? actualizadoEn,
    bool? borrado,
    DateTime? fecha,
    Value<String?> motivo = const Value.absent(),
  }) => FilaDiaSinClase(
    id: id ?? this.id,
    actualizadoEn: actualizadoEn ?? this.actualizadoEn,
    borrado: borrado ?? this.borrado,
    fecha: fecha ?? this.fecha,
    motivo: motivo.present ? motivo.value : this.motivo,
  );
  FilaDiaSinClase copyWithCompanion(DiasSinClaseCompanion data) {
    return FilaDiaSinClase(
      id: data.id.present ? data.id.value : this.id,
      actualizadoEn: data.actualizadoEn.present
          ? data.actualizadoEn.value
          : this.actualizadoEn,
      borrado: data.borrado.present ? data.borrado.value : this.borrado,
      fecha: data.fecha.present ? data.fecha.value : this.fecha,
      motivo: data.motivo.present ? data.motivo.value : this.motivo,
    );
  }

  @override
  String toString() {
    return (StringBuffer('FilaDiaSinClase(')
          ..write('id: $id, ')
          ..write('actualizadoEn: $actualizadoEn, ')
          ..write('borrado: $borrado, ')
          ..write('fecha: $fecha, ')
          ..write('motivo: $motivo')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, actualizadoEn, borrado, fecha, motivo);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is FilaDiaSinClase &&
          other.id == this.id &&
          other.actualizadoEn == this.actualizadoEn &&
          other.borrado == this.borrado &&
          other.fecha == this.fecha &&
          other.motivo == this.motivo);
}

class DiasSinClaseCompanion extends UpdateCompanion<FilaDiaSinClase> {
  final Value<String> id;
  final Value<DateTime> actualizadoEn;
  final Value<bool> borrado;
  final Value<DateTime> fecha;
  final Value<String?> motivo;
  final Value<int> rowid;
  const DiasSinClaseCompanion({
    this.id = const Value.absent(),
    this.actualizadoEn = const Value.absent(),
    this.borrado = const Value.absent(),
    this.fecha = const Value.absent(),
    this.motivo = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  DiasSinClaseCompanion.insert({
    required String id,
    this.actualizadoEn = const Value.absent(),
    this.borrado = const Value.absent(),
    required DateTime fecha,
    this.motivo = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       fecha = Value(fecha);
  static Insertable<FilaDiaSinClase> custom({
    Expression<String>? id,
    Expression<DateTime>? actualizadoEn,
    Expression<bool>? borrado,
    Expression<DateTime>? fecha,
    Expression<String>? motivo,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (actualizadoEn != null) 'actualizado_en': actualizadoEn,
      if (borrado != null) 'borrado': borrado,
      if (fecha != null) 'fecha': fecha,
      if (motivo != null) 'motivo': motivo,
      if (rowid != null) 'rowid': rowid,
    });
  }

  DiasSinClaseCompanion copyWith({
    Value<String>? id,
    Value<DateTime>? actualizadoEn,
    Value<bool>? borrado,
    Value<DateTime>? fecha,
    Value<String?>? motivo,
    Value<int>? rowid,
  }) {
    return DiasSinClaseCompanion(
      id: id ?? this.id,
      actualizadoEn: actualizadoEn ?? this.actualizadoEn,
      borrado: borrado ?? this.borrado,
      fecha: fecha ?? this.fecha,
      motivo: motivo ?? this.motivo,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (actualizadoEn.present) {
      map['actualizado_en'] = Variable<DateTime>(actualizadoEn.value);
    }
    if (borrado.present) {
      map['borrado'] = Variable<bool>(borrado.value);
    }
    if (fecha.present) {
      map['fecha'] = Variable<DateTime>(fecha.value);
    }
    if (motivo.present) {
      map['motivo'] = Variable<String>(motivo.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DiasSinClaseCompanion(')
          ..write('id: $id, ')
          ..write('actualizadoEn: $actualizadoEn, ')
          ..write('borrado: $borrado, ')
          ..write('fecha: $fecha, ')
          ..write('motivo: $motivo, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CuentasAtrasTable extends CuentasAtras
    with TableInfo<$CuentasAtrasTable, FilaCuentaAtras> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CuentasAtrasTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _actualizadoEnMeta = const VerificationMeta(
    'actualizadoEn',
  );
  @override
  late final GeneratedColumn<DateTime> actualizadoEn =
      GeneratedColumn<DateTime>(
        'actualizado_en',
        aliasedName,
        false,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
        defaultValue: currentDateAndTime,
      );
  static const VerificationMeta _borradoMeta = const VerificationMeta(
    'borrado',
  );
  @override
  late final GeneratedColumn<bool> borrado = GeneratedColumn<bool>(
    'borrado',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("borrado" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _nombreMeta = const VerificationMeta('nombre');
  @override
  late final GeneratedColumn<String> nombre = GeneratedColumn<String>(
    'nombre',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _fechaMeta = const VerificationMeta('fecha');
  @override
  late final GeneratedColumn<DateTime> fecha = GeneratedColumn<DateTime>(
    'fecha',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    actualizadoEn,
    borrado,
    nombre,
    fecha,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cuentas_atras';
  @override
  VerificationContext validateIntegrity(
    Insertable<FilaCuentaAtras> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('actualizado_en')) {
      context.handle(
        _actualizadoEnMeta,
        actualizadoEn.isAcceptableOrUnknown(
          data['actualizado_en']!,
          _actualizadoEnMeta,
        ),
      );
    }
    if (data.containsKey('borrado')) {
      context.handle(
        _borradoMeta,
        borrado.isAcceptableOrUnknown(data['borrado']!, _borradoMeta),
      );
    }
    if (data.containsKey('nombre')) {
      context.handle(
        _nombreMeta,
        nombre.isAcceptableOrUnknown(data['nombre']!, _nombreMeta),
      );
    } else if (isInserting) {
      context.missing(_nombreMeta);
    }
    if (data.containsKey('fecha')) {
      context.handle(
        _fechaMeta,
        fecha.isAcceptableOrUnknown(data['fecha']!, _fechaMeta),
      );
    } else if (isInserting) {
      context.missing(_fechaMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  FilaCuentaAtras map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return FilaCuentaAtras(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      actualizadoEn: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}actualizado_en'],
      )!,
      borrado: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}borrado'],
      )!,
      nombre: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}nombre'],
      )!,
      fecha: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}fecha'],
      )!,
    );
  }

  @override
  $CuentasAtrasTable createAlias(String alias) {
    return $CuentasAtrasTable(attachedDatabase, alias);
  }
}

class FilaCuentaAtras extends DataClass implements Insertable<FilaCuentaAtras> {
  final String id;
  final DateTime actualizadoEn;
  final bool borrado;
  final String nombre;
  final DateTime fecha;
  const FilaCuentaAtras({
    required this.id,
    required this.actualizadoEn,
    required this.borrado,
    required this.nombre,
    required this.fecha,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['actualizado_en'] = Variable<DateTime>(actualizadoEn);
    map['borrado'] = Variable<bool>(borrado);
    map['nombre'] = Variable<String>(nombre);
    map['fecha'] = Variable<DateTime>(fecha);
    return map;
  }

  CuentasAtrasCompanion toCompanion(bool nullToAbsent) {
    return CuentasAtrasCompanion(
      id: Value(id),
      actualizadoEn: Value(actualizadoEn),
      borrado: Value(borrado),
      nombre: Value(nombre),
      fecha: Value(fecha),
    );
  }

  factory FilaCuentaAtras.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return FilaCuentaAtras(
      id: serializer.fromJson<String>(json['id']),
      actualizadoEn: serializer.fromJson<DateTime>(json['actualizadoEn']),
      borrado: serializer.fromJson<bool>(json['borrado']),
      nombre: serializer.fromJson<String>(json['nombre']),
      fecha: serializer.fromJson<DateTime>(json['fecha']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'actualizadoEn': serializer.toJson<DateTime>(actualizadoEn),
      'borrado': serializer.toJson<bool>(borrado),
      'nombre': serializer.toJson<String>(nombre),
      'fecha': serializer.toJson<DateTime>(fecha),
    };
  }

  FilaCuentaAtras copyWith({
    String? id,
    DateTime? actualizadoEn,
    bool? borrado,
    String? nombre,
    DateTime? fecha,
  }) => FilaCuentaAtras(
    id: id ?? this.id,
    actualizadoEn: actualizadoEn ?? this.actualizadoEn,
    borrado: borrado ?? this.borrado,
    nombre: nombre ?? this.nombre,
    fecha: fecha ?? this.fecha,
  );
  FilaCuentaAtras copyWithCompanion(CuentasAtrasCompanion data) {
    return FilaCuentaAtras(
      id: data.id.present ? data.id.value : this.id,
      actualizadoEn: data.actualizadoEn.present
          ? data.actualizadoEn.value
          : this.actualizadoEn,
      borrado: data.borrado.present ? data.borrado.value : this.borrado,
      nombre: data.nombre.present ? data.nombre.value : this.nombre,
      fecha: data.fecha.present ? data.fecha.value : this.fecha,
    );
  }

  @override
  String toString() {
    return (StringBuffer('FilaCuentaAtras(')
          ..write('id: $id, ')
          ..write('actualizadoEn: $actualizadoEn, ')
          ..write('borrado: $borrado, ')
          ..write('nombre: $nombre, ')
          ..write('fecha: $fecha')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, actualizadoEn, borrado, nombre, fecha);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is FilaCuentaAtras &&
          other.id == this.id &&
          other.actualizadoEn == this.actualizadoEn &&
          other.borrado == this.borrado &&
          other.nombre == this.nombre &&
          other.fecha == this.fecha);
}

class CuentasAtrasCompanion extends UpdateCompanion<FilaCuentaAtras> {
  final Value<String> id;
  final Value<DateTime> actualizadoEn;
  final Value<bool> borrado;
  final Value<String> nombre;
  final Value<DateTime> fecha;
  final Value<int> rowid;
  const CuentasAtrasCompanion({
    this.id = const Value.absent(),
    this.actualizadoEn = const Value.absent(),
    this.borrado = const Value.absent(),
    this.nombre = const Value.absent(),
    this.fecha = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CuentasAtrasCompanion.insert({
    required String id,
    this.actualizadoEn = const Value.absent(),
    this.borrado = const Value.absent(),
    required String nombre,
    required DateTime fecha,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       nombre = Value(nombre),
       fecha = Value(fecha);
  static Insertable<FilaCuentaAtras> custom({
    Expression<String>? id,
    Expression<DateTime>? actualizadoEn,
    Expression<bool>? borrado,
    Expression<String>? nombre,
    Expression<DateTime>? fecha,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (actualizadoEn != null) 'actualizado_en': actualizadoEn,
      if (borrado != null) 'borrado': borrado,
      if (nombre != null) 'nombre': nombre,
      if (fecha != null) 'fecha': fecha,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CuentasAtrasCompanion copyWith({
    Value<String>? id,
    Value<DateTime>? actualizadoEn,
    Value<bool>? borrado,
    Value<String>? nombre,
    Value<DateTime>? fecha,
    Value<int>? rowid,
  }) {
    return CuentasAtrasCompanion(
      id: id ?? this.id,
      actualizadoEn: actualizadoEn ?? this.actualizadoEn,
      borrado: borrado ?? this.borrado,
      nombre: nombre ?? this.nombre,
      fecha: fecha ?? this.fecha,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (actualizadoEn.present) {
      map['actualizado_en'] = Variable<DateTime>(actualizadoEn.value);
    }
    if (borrado.present) {
      map['borrado'] = Variable<bool>(borrado.value);
    }
    if (nombre.present) {
      map['nombre'] = Variable<String>(nombre.value);
    }
    if (fecha.present) {
      map['fecha'] = Variable<DateTime>(fecha.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CuentasAtrasCompanion(')
          ..write('id: $id, ')
          ..write('actualizadoEn: $actualizadoEn, ')
          ..write('borrado: $borrado, ')
          ..write('nombre: $nombre, ')
          ..write('fecha: $fecha, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $NotasTable extends Notas with TableInfo<$NotasTable, FilaNota> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $NotasTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _actualizadoEnMeta = const VerificationMeta(
    'actualizadoEn',
  );
  @override
  late final GeneratedColumn<DateTime> actualizadoEn =
      GeneratedColumn<DateTime>(
        'actualizado_en',
        aliasedName,
        false,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
        defaultValue: currentDateAndTime,
      );
  static const VerificationMeta _borradoMeta = const VerificationMeta(
    'borrado',
  );
  @override
  late final GeneratedColumn<bool> borrado = GeneratedColumn<bool>(
    'borrado',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("borrado" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _asignaturaIdMeta = const VerificationMeta(
    'asignaturaId',
  );
  @override
  late final GeneratedColumn<String> asignaturaId = GeneratedColumn<String>(
    'asignatura_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _descripcionMeta = const VerificationMeta(
    'descripcion',
  );
  @override
  late final GeneratedColumn<String> descripcion = GeneratedColumn<String>(
    'descripcion',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _valorMeta = const VerificationMeta('valor');
  @override
  late final GeneratedColumn<double> valor = GeneratedColumn<double>(
    'valor',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _pesoMeta = const VerificationMeta('peso');
  @override
  late final GeneratedColumn<double> peso = GeneratedColumn<double>(
    'peso',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _evaluacionMeta = const VerificationMeta(
    'evaluacion',
  );
  @override
  late final GeneratedColumn<int> evaluacion = GeneratedColumn<int>(
    'evaluacion',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _fechaMeta = const VerificationMeta('fecha');
  @override
  late final GeneratedColumn<DateTime> fecha = GeneratedColumn<DateTime>(
    'fecha',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    actualizadoEn,
    borrado,
    asignaturaId,
    descripcion,
    valor,
    peso,
    evaluacion,
    fecha,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'notas';
  @override
  VerificationContext validateIntegrity(
    Insertable<FilaNota> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('actualizado_en')) {
      context.handle(
        _actualizadoEnMeta,
        actualizadoEn.isAcceptableOrUnknown(
          data['actualizado_en']!,
          _actualizadoEnMeta,
        ),
      );
    }
    if (data.containsKey('borrado')) {
      context.handle(
        _borradoMeta,
        borrado.isAcceptableOrUnknown(data['borrado']!, _borradoMeta),
      );
    }
    if (data.containsKey('asignatura_id')) {
      context.handle(
        _asignaturaIdMeta,
        asignaturaId.isAcceptableOrUnknown(
          data['asignatura_id']!,
          _asignaturaIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_asignaturaIdMeta);
    }
    if (data.containsKey('descripcion')) {
      context.handle(
        _descripcionMeta,
        descripcion.isAcceptableOrUnknown(
          data['descripcion']!,
          _descripcionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_descripcionMeta);
    }
    if (data.containsKey('valor')) {
      context.handle(
        _valorMeta,
        valor.isAcceptableOrUnknown(data['valor']!, _valorMeta),
      );
    } else if (isInserting) {
      context.missing(_valorMeta);
    }
    if (data.containsKey('peso')) {
      context.handle(
        _pesoMeta,
        peso.isAcceptableOrUnknown(data['peso']!, _pesoMeta),
      );
    } else if (isInserting) {
      context.missing(_pesoMeta);
    }
    if (data.containsKey('evaluacion')) {
      context.handle(
        _evaluacionMeta,
        evaluacion.isAcceptableOrUnknown(data['evaluacion']!, _evaluacionMeta),
      );
    } else if (isInserting) {
      context.missing(_evaluacionMeta);
    }
    if (data.containsKey('fecha')) {
      context.handle(
        _fechaMeta,
        fecha.isAcceptableOrUnknown(data['fecha']!, _fechaMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  FilaNota map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return FilaNota(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      actualizadoEn: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}actualizado_en'],
      )!,
      borrado: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}borrado'],
      )!,
      asignaturaId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}asignatura_id'],
      )!,
      descripcion: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}descripcion'],
      )!,
      valor: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}valor'],
      )!,
      peso: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}peso'],
      )!,
      evaluacion: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}evaluacion'],
      )!,
      fecha: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}fecha'],
      ),
    );
  }

  @override
  $NotasTable createAlias(String alias) {
    return $NotasTable(attachedDatabase, alias);
  }
}

class FilaNota extends DataClass implements Insertable<FilaNota> {
  final String id;
  final DateTime actualizadoEn;
  final bool borrado;
  final String asignaturaId;
  final String descripcion;
  final double valor;
  final double peso;
  final int evaluacion;
  final DateTime? fecha;
  const FilaNota({
    required this.id,
    required this.actualizadoEn,
    required this.borrado,
    required this.asignaturaId,
    required this.descripcion,
    required this.valor,
    required this.peso,
    required this.evaluacion,
    this.fecha,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['actualizado_en'] = Variable<DateTime>(actualizadoEn);
    map['borrado'] = Variable<bool>(borrado);
    map['asignatura_id'] = Variable<String>(asignaturaId);
    map['descripcion'] = Variable<String>(descripcion);
    map['valor'] = Variable<double>(valor);
    map['peso'] = Variable<double>(peso);
    map['evaluacion'] = Variable<int>(evaluacion);
    if (!nullToAbsent || fecha != null) {
      map['fecha'] = Variable<DateTime>(fecha);
    }
    return map;
  }

  NotasCompanion toCompanion(bool nullToAbsent) {
    return NotasCompanion(
      id: Value(id),
      actualizadoEn: Value(actualizadoEn),
      borrado: Value(borrado),
      asignaturaId: Value(asignaturaId),
      descripcion: Value(descripcion),
      valor: Value(valor),
      peso: Value(peso),
      evaluacion: Value(evaluacion),
      fecha: fecha == null && nullToAbsent
          ? const Value.absent()
          : Value(fecha),
    );
  }

  factory FilaNota.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return FilaNota(
      id: serializer.fromJson<String>(json['id']),
      actualizadoEn: serializer.fromJson<DateTime>(json['actualizadoEn']),
      borrado: serializer.fromJson<bool>(json['borrado']),
      asignaturaId: serializer.fromJson<String>(json['asignaturaId']),
      descripcion: serializer.fromJson<String>(json['descripcion']),
      valor: serializer.fromJson<double>(json['valor']),
      peso: serializer.fromJson<double>(json['peso']),
      evaluacion: serializer.fromJson<int>(json['evaluacion']),
      fecha: serializer.fromJson<DateTime?>(json['fecha']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'actualizadoEn': serializer.toJson<DateTime>(actualizadoEn),
      'borrado': serializer.toJson<bool>(borrado),
      'asignaturaId': serializer.toJson<String>(asignaturaId),
      'descripcion': serializer.toJson<String>(descripcion),
      'valor': serializer.toJson<double>(valor),
      'peso': serializer.toJson<double>(peso),
      'evaluacion': serializer.toJson<int>(evaluacion),
      'fecha': serializer.toJson<DateTime?>(fecha),
    };
  }

  FilaNota copyWith({
    String? id,
    DateTime? actualizadoEn,
    bool? borrado,
    String? asignaturaId,
    String? descripcion,
    double? valor,
    double? peso,
    int? evaluacion,
    Value<DateTime?> fecha = const Value.absent(),
  }) => FilaNota(
    id: id ?? this.id,
    actualizadoEn: actualizadoEn ?? this.actualizadoEn,
    borrado: borrado ?? this.borrado,
    asignaturaId: asignaturaId ?? this.asignaturaId,
    descripcion: descripcion ?? this.descripcion,
    valor: valor ?? this.valor,
    peso: peso ?? this.peso,
    evaluacion: evaluacion ?? this.evaluacion,
    fecha: fecha.present ? fecha.value : this.fecha,
  );
  FilaNota copyWithCompanion(NotasCompanion data) {
    return FilaNota(
      id: data.id.present ? data.id.value : this.id,
      actualizadoEn: data.actualizadoEn.present
          ? data.actualizadoEn.value
          : this.actualizadoEn,
      borrado: data.borrado.present ? data.borrado.value : this.borrado,
      asignaturaId: data.asignaturaId.present
          ? data.asignaturaId.value
          : this.asignaturaId,
      descripcion: data.descripcion.present
          ? data.descripcion.value
          : this.descripcion,
      valor: data.valor.present ? data.valor.value : this.valor,
      peso: data.peso.present ? data.peso.value : this.peso,
      evaluacion: data.evaluacion.present
          ? data.evaluacion.value
          : this.evaluacion,
      fecha: data.fecha.present ? data.fecha.value : this.fecha,
    );
  }

  @override
  String toString() {
    return (StringBuffer('FilaNota(')
          ..write('id: $id, ')
          ..write('actualizadoEn: $actualizadoEn, ')
          ..write('borrado: $borrado, ')
          ..write('asignaturaId: $asignaturaId, ')
          ..write('descripcion: $descripcion, ')
          ..write('valor: $valor, ')
          ..write('peso: $peso, ')
          ..write('evaluacion: $evaluacion, ')
          ..write('fecha: $fecha')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    actualizadoEn,
    borrado,
    asignaturaId,
    descripcion,
    valor,
    peso,
    evaluacion,
    fecha,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is FilaNota &&
          other.id == this.id &&
          other.actualizadoEn == this.actualizadoEn &&
          other.borrado == this.borrado &&
          other.asignaturaId == this.asignaturaId &&
          other.descripcion == this.descripcion &&
          other.valor == this.valor &&
          other.peso == this.peso &&
          other.evaluacion == this.evaluacion &&
          other.fecha == this.fecha);
}

class NotasCompanion extends UpdateCompanion<FilaNota> {
  final Value<String> id;
  final Value<DateTime> actualizadoEn;
  final Value<bool> borrado;
  final Value<String> asignaturaId;
  final Value<String> descripcion;
  final Value<double> valor;
  final Value<double> peso;
  final Value<int> evaluacion;
  final Value<DateTime?> fecha;
  final Value<int> rowid;
  const NotasCompanion({
    this.id = const Value.absent(),
    this.actualizadoEn = const Value.absent(),
    this.borrado = const Value.absent(),
    this.asignaturaId = const Value.absent(),
    this.descripcion = const Value.absent(),
    this.valor = const Value.absent(),
    this.peso = const Value.absent(),
    this.evaluacion = const Value.absent(),
    this.fecha = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  NotasCompanion.insert({
    required String id,
    this.actualizadoEn = const Value.absent(),
    this.borrado = const Value.absent(),
    required String asignaturaId,
    required String descripcion,
    required double valor,
    required double peso,
    required int evaluacion,
    this.fecha = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       asignaturaId = Value(asignaturaId),
       descripcion = Value(descripcion),
       valor = Value(valor),
       peso = Value(peso),
       evaluacion = Value(evaluacion);
  static Insertable<FilaNota> custom({
    Expression<String>? id,
    Expression<DateTime>? actualizadoEn,
    Expression<bool>? borrado,
    Expression<String>? asignaturaId,
    Expression<String>? descripcion,
    Expression<double>? valor,
    Expression<double>? peso,
    Expression<int>? evaluacion,
    Expression<DateTime>? fecha,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (actualizadoEn != null) 'actualizado_en': actualizadoEn,
      if (borrado != null) 'borrado': borrado,
      if (asignaturaId != null) 'asignatura_id': asignaturaId,
      if (descripcion != null) 'descripcion': descripcion,
      if (valor != null) 'valor': valor,
      if (peso != null) 'peso': peso,
      if (evaluacion != null) 'evaluacion': evaluacion,
      if (fecha != null) 'fecha': fecha,
      if (rowid != null) 'rowid': rowid,
    });
  }

  NotasCompanion copyWith({
    Value<String>? id,
    Value<DateTime>? actualizadoEn,
    Value<bool>? borrado,
    Value<String>? asignaturaId,
    Value<String>? descripcion,
    Value<double>? valor,
    Value<double>? peso,
    Value<int>? evaluacion,
    Value<DateTime?>? fecha,
    Value<int>? rowid,
  }) {
    return NotasCompanion(
      id: id ?? this.id,
      actualizadoEn: actualizadoEn ?? this.actualizadoEn,
      borrado: borrado ?? this.borrado,
      asignaturaId: asignaturaId ?? this.asignaturaId,
      descripcion: descripcion ?? this.descripcion,
      valor: valor ?? this.valor,
      peso: peso ?? this.peso,
      evaluacion: evaluacion ?? this.evaluacion,
      fecha: fecha ?? this.fecha,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (actualizadoEn.present) {
      map['actualizado_en'] = Variable<DateTime>(actualizadoEn.value);
    }
    if (borrado.present) {
      map['borrado'] = Variable<bool>(borrado.value);
    }
    if (asignaturaId.present) {
      map['asignatura_id'] = Variable<String>(asignaturaId.value);
    }
    if (descripcion.present) {
      map['descripcion'] = Variable<String>(descripcion.value);
    }
    if (valor.present) {
      map['valor'] = Variable<double>(valor.value);
    }
    if (peso.present) {
      map['peso'] = Variable<double>(peso.value);
    }
    if (evaluacion.present) {
      map['evaluacion'] = Variable<int>(evaluacion.value);
    }
    if (fecha.present) {
      map['fecha'] = Variable<DateTime>(fecha.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('NotasCompanion(')
          ..write('id: $id, ')
          ..write('actualizadoEn: $actualizadoEn, ')
          ..write('borrado: $borrado, ')
          ..write('asignaturaId: $asignaturaId, ')
          ..write('descripcion: $descripcion, ')
          ..write('valor: $valor, ')
          ..write('peso: $peso, ')
          ..write('evaluacion: $evaluacion, ')
          ..write('fecha: $fecha, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $HabitosTable extends Habitos with TableInfo<$HabitosTable, FilaHabito> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $HabitosTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _actualizadoEnMeta = const VerificationMeta(
    'actualizadoEn',
  );
  @override
  late final GeneratedColumn<DateTime> actualizadoEn =
      GeneratedColumn<DateTime>(
        'actualizado_en',
        aliasedName,
        false,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
        defaultValue: currentDateAndTime,
      );
  static const VerificationMeta _borradoMeta = const VerificationMeta(
    'borrado',
  );
  @override
  late final GeneratedColumn<bool> borrado = GeneratedColumn<bool>(
    'borrado',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("borrado" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _nombreMeta = const VerificationMeta('nombre');
  @override
  late final GeneratedColumn<String> nombre = GeneratedColumn<String>(
    'nombre',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _iconoMeta = const VerificationMeta('icono');
  @override
  late final GeneratedColumn<String> icono = GeneratedColumn<String>(
    'icono',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _diasMeta = const VerificationMeta('dias');
  @override
  late final GeneratedColumn<String> dias = GeneratedColumn<String>(
    'dias',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _horaMeta = const VerificationMeta('hora');
  @override
  late final GeneratedColumn<int> hora = GeneratedColumn<int>(
    'hora',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _avisoMeta = const VerificationMeta('aviso');
  @override
  late final GeneratedColumn<bool> aviso = GeneratedColumn<bool>(
    'aviso',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("aviso" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _ordenMeta = const VerificationMeta('orden');
  @override
  late final GeneratedColumn<int> orden = GeneratedColumn<int>(
    'orden',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    actualizadoEn,
    borrado,
    nombre,
    icono,
    dias,
    hora,
    aviso,
    orden,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'habitos';
  @override
  VerificationContext validateIntegrity(
    Insertable<FilaHabito> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('actualizado_en')) {
      context.handle(
        _actualizadoEnMeta,
        actualizadoEn.isAcceptableOrUnknown(
          data['actualizado_en']!,
          _actualizadoEnMeta,
        ),
      );
    }
    if (data.containsKey('borrado')) {
      context.handle(
        _borradoMeta,
        borrado.isAcceptableOrUnknown(data['borrado']!, _borradoMeta),
      );
    }
    if (data.containsKey('nombre')) {
      context.handle(
        _nombreMeta,
        nombre.isAcceptableOrUnknown(data['nombre']!, _nombreMeta),
      );
    } else if (isInserting) {
      context.missing(_nombreMeta);
    }
    if (data.containsKey('icono')) {
      context.handle(
        _iconoMeta,
        icono.isAcceptableOrUnknown(data['icono']!, _iconoMeta),
      );
    } else if (isInserting) {
      context.missing(_iconoMeta);
    }
    if (data.containsKey('dias')) {
      context.handle(
        _diasMeta,
        dias.isAcceptableOrUnknown(data['dias']!, _diasMeta),
      );
    } else if (isInserting) {
      context.missing(_diasMeta);
    }
    if (data.containsKey('hora')) {
      context.handle(
        _horaMeta,
        hora.isAcceptableOrUnknown(data['hora']!, _horaMeta),
      );
    }
    if (data.containsKey('aviso')) {
      context.handle(
        _avisoMeta,
        aviso.isAcceptableOrUnknown(data['aviso']!, _avisoMeta),
      );
    }
    if (data.containsKey('orden')) {
      context.handle(
        _ordenMeta,
        orden.isAcceptableOrUnknown(data['orden']!, _ordenMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  FilaHabito map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return FilaHabito(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      actualizadoEn: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}actualizado_en'],
      )!,
      borrado: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}borrado'],
      )!,
      nombre: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}nombre'],
      )!,
      icono: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}icono'],
      )!,
      dias: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}dias'],
      )!,
      hora: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}hora'],
      ),
      aviso: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}aviso'],
      )!,
      orden: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}orden'],
      )!,
    );
  }

  @override
  $HabitosTable createAlias(String alias) {
    return $HabitosTable(attachedDatabase, alias);
  }
}

class FilaHabito extends DataClass implements Insertable<FilaHabito> {
  final String id;
  final DateTime actualizadoEn;
  final bool borrado;
  final String nombre;

  /// Clave del icono (ver iconos_habito.dart).
  final String icono;

  /// Días en que toca, separados por comas: "1,3,5" = lunes, miércoles y viernes.
  final String dias;

  /// Minutos desde medianoche (opcional).
  final int? hora;

  /// Si avisa con una notificación a su hora.
  final bool aviso;
  final int orden;
  const FilaHabito({
    required this.id,
    required this.actualizadoEn,
    required this.borrado,
    required this.nombre,
    required this.icono,
    required this.dias,
    this.hora,
    required this.aviso,
    required this.orden,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['actualizado_en'] = Variable<DateTime>(actualizadoEn);
    map['borrado'] = Variable<bool>(borrado);
    map['nombre'] = Variable<String>(nombre);
    map['icono'] = Variable<String>(icono);
    map['dias'] = Variable<String>(dias);
    if (!nullToAbsent || hora != null) {
      map['hora'] = Variable<int>(hora);
    }
    map['aviso'] = Variable<bool>(aviso);
    map['orden'] = Variable<int>(orden);
    return map;
  }

  HabitosCompanion toCompanion(bool nullToAbsent) {
    return HabitosCompanion(
      id: Value(id),
      actualizadoEn: Value(actualizadoEn),
      borrado: Value(borrado),
      nombre: Value(nombre),
      icono: Value(icono),
      dias: Value(dias),
      hora: hora == null && nullToAbsent ? const Value.absent() : Value(hora),
      aviso: Value(aviso),
      orden: Value(orden),
    );
  }

  factory FilaHabito.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return FilaHabito(
      id: serializer.fromJson<String>(json['id']),
      actualizadoEn: serializer.fromJson<DateTime>(json['actualizadoEn']),
      borrado: serializer.fromJson<bool>(json['borrado']),
      nombre: serializer.fromJson<String>(json['nombre']),
      icono: serializer.fromJson<String>(json['icono']),
      dias: serializer.fromJson<String>(json['dias']),
      hora: serializer.fromJson<int?>(json['hora']),
      aviso: serializer.fromJson<bool>(json['aviso']),
      orden: serializer.fromJson<int>(json['orden']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'actualizadoEn': serializer.toJson<DateTime>(actualizadoEn),
      'borrado': serializer.toJson<bool>(borrado),
      'nombre': serializer.toJson<String>(nombre),
      'icono': serializer.toJson<String>(icono),
      'dias': serializer.toJson<String>(dias),
      'hora': serializer.toJson<int?>(hora),
      'aviso': serializer.toJson<bool>(aviso),
      'orden': serializer.toJson<int>(orden),
    };
  }

  FilaHabito copyWith({
    String? id,
    DateTime? actualizadoEn,
    bool? borrado,
    String? nombre,
    String? icono,
    String? dias,
    Value<int?> hora = const Value.absent(),
    bool? aviso,
    int? orden,
  }) => FilaHabito(
    id: id ?? this.id,
    actualizadoEn: actualizadoEn ?? this.actualizadoEn,
    borrado: borrado ?? this.borrado,
    nombre: nombre ?? this.nombre,
    icono: icono ?? this.icono,
    dias: dias ?? this.dias,
    hora: hora.present ? hora.value : this.hora,
    aviso: aviso ?? this.aviso,
    orden: orden ?? this.orden,
  );
  FilaHabito copyWithCompanion(HabitosCompanion data) {
    return FilaHabito(
      id: data.id.present ? data.id.value : this.id,
      actualizadoEn: data.actualizadoEn.present
          ? data.actualizadoEn.value
          : this.actualizadoEn,
      borrado: data.borrado.present ? data.borrado.value : this.borrado,
      nombre: data.nombre.present ? data.nombre.value : this.nombre,
      icono: data.icono.present ? data.icono.value : this.icono,
      dias: data.dias.present ? data.dias.value : this.dias,
      hora: data.hora.present ? data.hora.value : this.hora,
      aviso: data.aviso.present ? data.aviso.value : this.aviso,
      orden: data.orden.present ? data.orden.value : this.orden,
    );
  }

  @override
  String toString() {
    return (StringBuffer('FilaHabito(')
          ..write('id: $id, ')
          ..write('actualizadoEn: $actualizadoEn, ')
          ..write('borrado: $borrado, ')
          ..write('nombre: $nombre, ')
          ..write('icono: $icono, ')
          ..write('dias: $dias, ')
          ..write('hora: $hora, ')
          ..write('aviso: $aviso, ')
          ..write('orden: $orden')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    actualizadoEn,
    borrado,
    nombre,
    icono,
    dias,
    hora,
    aviso,
    orden,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is FilaHabito &&
          other.id == this.id &&
          other.actualizadoEn == this.actualizadoEn &&
          other.borrado == this.borrado &&
          other.nombre == this.nombre &&
          other.icono == this.icono &&
          other.dias == this.dias &&
          other.hora == this.hora &&
          other.aviso == this.aviso &&
          other.orden == this.orden);
}

class HabitosCompanion extends UpdateCompanion<FilaHabito> {
  final Value<String> id;
  final Value<DateTime> actualizadoEn;
  final Value<bool> borrado;
  final Value<String> nombre;
  final Value<String> icono;
  final Value<String> dias;
  final Value<int?> hora;
  final Value<bool> aviso;
  final Value<int> orden;
  final Value<int> rowid;
  const HabitosCompanion({
    this.id = const Value.absent(),
    this.actualizadoEn = const Value.absent(),
    this.borrado = const Value.absent(),
    this.nombre = const Value.absent(),
    this.icono = const Value.absent(),
    this.dias = const Value.absent(),
    this.hora = const Value.absent(),
    this.aviso = const Value.absent(),
    this.orden = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  HabitosCompanion.insert({
    required String id,
    this.actualizadoEn = const Value.absent(),
    this.borrado = const Value.absent(),
    required String nombre,
    required String icono,
    required String dias,
    this.hora = const Value.absent(),
    this.aviso = const Value.absent(),
    this.orden = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       nombre = Value(nombre),
       icono = Value(icono),
       dias = Value(dias);
  static Insertable<FilaHabito> custom({
    Expression<String>? id,
    Expression<DateTime>? actualizadoEn,
    Expression<bool>? borrado,
    Expression<String>? nombre,
    Expression<String>? icono,
    Expression<String>? dias,
    Expression<int>? hora,
    Expression<bool>? aviso,
    Expression<int>? orden,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (actualizadoEn != null) 'actualizado_en': actualizadoEn,
      if (borrado != null) 'borrado': borrado,
      if (nombre != null) 'nombre': nombre,
      if (icono != null) 'icono': icono,
      if (dias != null) 'dias': dias,
      if (hora != null) 'hora': hora,
      if (aviso != null) 'aviso': aviso,
      if (orden != null) 'orden': orden,
      if (rowid != null) 'rowid': rowid,
    });
  }

  HabitosCompanion copyWith({
    Value<String>? id,
    Value<DateTime>? actualizadoEn,
    Value<bool>? borrado,
    Value<String>? nombre,
    Value<String>? icono,
    Value<String>? dias,
    Value<int?>? hora,
    Value<bool>? aviso,
    Value<int>? orden,
    Value<int>? rowid,
  }) {
    return HabitosCompanion(
      id: id ?? this.id,
      actualizadoEn: actualizadoEn ?? this.actualizadoEn,
      borrado: borrado ?? this.borrado,
      nombre: nombre ?? this.nombre,
      icono: icono ?? this.icono,
      dias: dias ?? this.dias,
      hora: hora ?? this.hora,
      aviso: aviso ?? this.aviso,
      orden: orden ?? this.orden,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (actualizadoEn.present) {
      map['actualizado_en'] = Variable<DateTime>(actualizadoEn.value);
    }
    if (borrado.present) {
      map['borrado'] = Variable<bool>(borrado.value);
    }
    if (nombre.present) {
      map['nombre'] = Variable<String>(nombre.value);
    }
    if (icono.present) {
      map['icono'] = Variable<String>(icono.value);
    }
    if (dias.present) {
      map['dias'] = Variable<String>(dias.value);
    }
    if (hora.present) {
      map['hora'] = Variable<int>(hora.value);
    }
    if (aviso.present) {
      map['aviso'] = Variable<bool>(aviso.value);
    }
    if (orden.present) {
      map['orden'] = Variable<int>(orden.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('HabitosCompanion(')
          ..write('id: $id, ')
          ..write('actualizadoEn: $actualizadoEn, ')
          ..write('borrado: $borrado, ')
          ..write('nombre: $nombre, ')
          ..write('icono: $icono, ')
          ..write('dias: $dias, ')
          ..write('hora: $hora, ')
          ..write('aviso: $aviso, ')
          ..write('orden: $orden, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $RegistrosHabitoTable extends RegistrosHabito
    with TableInfo<$RegistrosHabitoTable, FilaRegistroHabito> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $RegistrosHabitoTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _actualizadoEnMeta = const VerificationMeta(
    'actualizadoEn',
  );
  @override
  late final GeneratedColumn<DateTime> actualizadoEn =
      GeneratedColumn<DateTime>(
        'actualizado_en',
        aliasedName,
        false,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
        defaultValue: currentDateAndTime,
      );
  static const VerificationMeta _borradoMeta = const VerificationMeta(
    'borrado',
  );
  @override
  late final GeneratedColumn<bool> borrado = GeneratedColumn<bool>(
    'borrado',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("borrado" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _habitoIdMeta = const VerificationMeta(
    'habitoId',
  );
  @override
  late final GeneratedColumn<String> habitoId = GeneratedColumn<String>(
    'habito_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _fechaMeta = const VerificationMeta('fecha');
  @override
  late final GeneratedColumn<DateTime> fecha = GeneratedColumn<DateTime>(
    'fecha',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    actualizadoEn,
    borrado,
    habitoId,
    fecha,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'registros_habito';
  @override
  VerificationContext validateIntegrity(
    Insertable<FilaRegistroHabito> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('actualizado_en')) {
      context.handle(
        _actualizadoEnMeta,
        actualizadoEn.isAcceptableOrUnknown(
          data['actualizado_en']!,
          _actualizadoEnMeta,
        ),
      );
    }
    if (data.containsKey('borrado')) {
      context.handle(
        _borradoMeta,
        borrado.isAcceptableOrUnknown(data['borrado']!, _borradoMeta),
      );
    }
    if (data.containsKey('habito_id')) {
      context.handle(
        _habitoIdMeta,
        habitoId.isAcceptableOrUnknown(data['habito_id']!, _habitoIdMeta),
      );
    } else if (isInserting) {
      context.missing(_habitoIdMeta);
    }
    if (data.containsKey('fecha')) {
      context.handle(
        _fechaMeta,
        fecha.isAcceptableOrUnknown(data['fecha']!, _fechaMeta),
      );
    } else if (isInserting) {
      context.missing(_fechaMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  FilaRegistroHabito map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return FilaRegistroHabito(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      actualizadoEn: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}actualizado_en'],
      )!,
      borrado: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}borrado'],
      )!,
      habitoId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}habito_id'],
      )!,
      fecha: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}fecha'],
      )!,
    );
  }

  @override
  $RegistrosHabitoTable createAlias(String alias) {
    return $RegistrosHabitoTable(attachedDatabase, alias);
  }
}

class FilaRegistroHabito extends DataClass
    implements Insertable<FilaRegistroHabito> {
  final String id;
  final DateTime actualizadoEn;
  final bool borrado;
  final String habitoId;
  final DateTime fecha;
  const FilaRegistroHabito({
    required this.id,
    required this.actualizadoEn,
    required this.borrado,
    required this.habitoId,
    required this.fecha,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['actualizado_en'] = Variable<DateTime>(actualizadoEn);
    map['borrado'] = Variable<bool>(borrado);
    map['habito_id'] = Variable<String>(habitoId);
    map['fecha'] = Variable<DateTime>(fecha);
    return map;
  }

  RegistrosHabitoCompanion toCompanion(bool nullToAbsent) {
    return RegistrosHabitoCompanion(
      id: Value(id),
      actualizadoEn: Value(actualizadoEn),
      borrado: Value(borrado),
      habitoId: Value(habitoId),
      fecha: Value(fecha),
    );
  }

  factory FilaRegistroHabito.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return FilaRegistroHabito(
      id: serializer.fromJson<String>(json['id']),
      actualizadoEn: serializer.fromJson<DateTime>(json['actualizadoEn']),
      borrado: serializer.fromJson<bool>(json['borrado']),
      habitoId: serializer.fromJson<String>(json['habitoId']),
      fecha: serializer.fromJson<DateTime>(json['fecha']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'actualizadoEn': serializer.toJson<DateTime>(actualizadoEn),
      'borrado': serializer.toJson<bool>(borrado),
      'habitoId': serializer.toJson<String>(habitoId),
      'fecha': serializer.toJson<DateTime>(fecha),
    };
  }

  FilaRegistroHabito copyWith({
    String? id,
    DateTime? actualizadoEn,
    bool? borrado,
    String? habitoId,
    DateTime? fecha,
  }) => FilaRegistroHabito(
    id: id ?? this.id,
    actualizadoEn: actualizadoEn ?? this.actualizadoEn,
    borrado: borrado ?? this.borrado,
    habitoId: habitoId ?? this.habitoId,
    fecha: fecha ?? this.fecha,
  );
  FilaRegistroHabito copyWithCompanion(RegistrosHabitoCompanion data) {
    return FilaRegistroHabito(
      id: data.id.present ? data.id.value : this.id,
      actualizadoEn: data.actualizadoEn.present
          ? data.actualizadoEn.value
          : this.actualizadoEn,
      borrado: data.borrado.present ? data.borrado.value : this.borrado,
      habitoId: data.habitoId.present ? data.habitoId.value : this.habitoId,
      fecha: data.fecha.present ? data.fecha.value : this.fecha,
    );
  }

  @override
  String toString() {
    return (StringBuffer('FilaRegistroHabito(')
          ..write('id: $id, ')
          ..write('actualizadoEn: $actualizadoEn, ')
          ..write('borrado: $borrado, ')
          ..write('habitoId: $habitoId, ')
          ..write('fecha: $fecha')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, actualizadoEn, borrado, habitoId, fecha);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is FilaRegistroHabito &&
          other.id == this.id &&
          other.actualizadoEn == this.actualizadoEn &&
          other.borrado == this.borrado &&
          other.habitoId == this.habitoId &&
          other.fecha == this.fecha);
}

class RegistrosHabitoCompanion extends UpdateCompanion<FilaRegistroHabito> {
  final Value<String> id;
  final Value<DateTime> actualizadoEn;
  final Value<bool> borrado;
  final Value<String> habitoId;
  final Value<DateTime> fecha;
  final Value<int> rowid;
  const RegistrosHabitoCompanion({
    this.id = const Value.absent(),
    this.actualizadoEn = const Value.absent(),
    this.borrado = const Value.absent(),
    this.habitoId = const Value.absent(),
    this.fecha = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  RegistrosHabitoCompanion.insert({
    required String id,
    this.actualizadoEn = const Value.absent(),
    this.borrado = const Value.absent(),
    required String habitoId,
    required DateTime fecha,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       habitoId = Value(habitoId),
       fecha = Value(fecha);
  static Insertable<FilaRegistroHabito> custom({
    Expression<String>? id,
    Expression<DateTime>? actualizadoEn,
    Expression<bool>? borrado,
    Expression<String>? habitoId,
    Expression<DateTime>? fecha,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (actualizadoEn != null) 'actualizado_en': actualizadoEn,
      if (borrado != null) 'borrado': borrado,
      if (habitoId != null) 'habito_id': habitoId,
      if (fecha != null) 'fecha': fecha,
      if (rowid != null) 'rowid': rowid,
    });
  }

  RegistrosHabitoCompanion copyWith({
    Value<String>? id,
    Value<DateTime>? actualizadoEn,
    Value<bool>? borrado,
    Value<String>? habitoId,
    Value<DateTime>? fecha,
    Value<int>? rowid,
  }) {
    return RegistrosHabitoCompanion(
      id: id ?? this.id,
      actualizadoEn: actualizadoEn ?? this.actualizadoEn,
      borrado: borrado ?? this.borrado,
      habitoId: habitoId ?? this.habitoId,
      fecha: fecha ?? this.fecha,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (actualizadoEn.present) {
      map['actualizado_en'] = Variable<DateTime>(actualizadoEn.value);
    }
    if (borrado.present) {
      map['borrado'] = Variable<bool>(borrado.value);
    }
    if (habitoId.present) {
      map['habito_id'] = Variable<String>(habitoId.value);
    }
    if (fecha.present) {
      map['fecha'] = Variable<DateTime>(fecha.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('RegistrosHabitoCompanion(')
          ..write('id: $id, ')
          ..write('actualizadoEn: $actualizadoEn, ')
          ..write('borrado: $borrado, ')
          ..write('habitoId: $habitoId, ')
          ..write('fecha: $fecha, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SesionesEstudioTable extends SesionesEstudio
    with TableInfo<$SesionesEstudioTable, FilaSesion> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SesionesEstudioTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _actualizadoEnMeta = const VerificationMeta(
    'actualizadoEn',
  );
  @override
  late final GeneratedColumn<DateTime> actualizadoEn =
      GeneratedColumn<DateTime>(
        'actualizado_en',
        aliasedName,
        false,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
        defaultValue: currentDateAndTime,
      );
  static const VerificationMeta _borradoMeta = const VerificationMeta(
    'borrado',
  );
  @override
  late final GeneratedColumn<bool> borrado = GeneratedColumn<bool>(
    'borrado',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("borrado" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _asignaturaIdMeta = const VerificationMeta(
    'asignaturaId',
  );
  @override
  late final GeneratedColumn<String> asignaturaId = GeneratedColumn<String>(
    'asignatura_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _inicioMeta = const VerificationMeta('inicio');
  @override
  late final GeneratedColumn<DateTime> inicio = GeneratedColumn<DateTime>(
    'inicio',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _minutosMeta = const VerificationMeta(
    'minutos',
  );
  @override
  late final GeneratedColumn<int> minutos = GeneratedColumn<int>(
    'minutos',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    actualizadoEn,
    borrado,
    asignaturaId,
    inicio,
    minutos,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sesiones_estudio';
  @override
  VerificationContext validateIntegrity(
    Insertable<FilaSesion> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('actualizado_en')) {
      context.handle(
        _actualizadoEnMeta,
        actualizadoEn.isAcceptableOrUnknown(
          data['actualizado_en']!,
          _actualizadoEnMeta,
        ),
      );
    }
    if (data.containsKey('borrado')) {
      context.handle(
        _borradoMeta,
        borrado.isAcceptableOrUnknown(data['borrado']!, _borradoMeta),
      );
    }
    if (data.containsKey('asignatura_id')) {
      context.handle(
        _asignaturaIdMeta,
        asignaturaId.isAcceptableOrUnknown(
          data['asignatura_id']!,
          _asignaturaIdMeta,
        ),
      );
    }
    if (data.containsKey('inicio')) {
      context.handle(
        _inicioMeta,
        inicio.isAcceptableOrUnknown(data['inicio']!, _inicioMeta),
      );
    } else if (isInserting) {
      context.missing(_inicioMeta);
    }
    if (data.containsKey('minutos')) {
      context.handle(
        _minutosMeta,
        minutos.isAcceptableOrUnknown(data['minutos']!, _minutosMeta),
      );
    } else if (isInserting) {
      context.missing(_minutosMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  FilaSesion map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return FilaSesion(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      actualizadoEn: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}actualizado_en'],
      )!,
      borrado: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}borrado'],
      )!,
      asignaturaId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}asignatura_id'],
      ),
      inicio: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}inicio'],
      )!,
      minutos: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}minutos'],
      )!,
    );
  }

  @override
  $SesionesEstudioTable createAlias(String alias) {
    return $SesionesEstudioTable(attachedDatabase, alias);
  }
}

class FilaSesion extends DataClass implements Insertable<FilaSesion> {
  final String id;
  final DateTime actualizadoEn;
  final bool borrado;
  final String? asignaturaId;
  final DateTime inicio;
  final int minutos;
  const FilaSesion({
    required this.id,
    required this.actualizadoEn,
    required this.borrado,
    this.asignaturaId,
    required this.inicio,
    required this.minutos,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['actualizado_en'] = Variable<DateTime>(actualizadoEn);
    map['borrado'] = Variable<bool>(borrado);
    if (!nullToAbsent || asignaturaId != null) {
      map['asignatura_id'] = Variable<String>(asignaturaId);
    }
    map['inicio'] = Variable<DateTime>(inicio);
    map['minutos'] = Variable<int>(minutos);
    return map;
  }

  SesionesEstudioCompanion toCompanion(bool nullToAbsent) {
    return SesionesEstudioCompanion(
      id: Value(id),
      actualizadoEn: Value(actualizadoEn),
      borrado: Value(borrado),
      asignaturaId: asignaturaId == null && nullToAbsent
          ? const Value.absent()
          : Value(asignaturaId),
      inicio: Value(inicio),
      minutos: Value(minutos),
    );
  }

  factory FilaSesion.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return FilaSesion(
      id: serializer.fromJson<String>(json['id']),
      actualizadoEn: serializer.fromJson<DateTime>(json['actualizadoEn']),
      borrado: serializer.fromJson<bool>(json['borrado']),
      asignaturaId: serializer.fromJson<String?>(json['asignaturaId']),
      inicio: serializer.fromJson<DateTime>(json['inicio']),
      minutos: serializer.fromJson<int>(json['minutos']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'actualizadoEn': serializer.toJson<DateTime>(actualizadoEn),
      'borrado': serializer.toJson<bool>(borrado),
      'asignaturaId': serializer.toJson<String?>(asignaturaId),
      'inicio': serializer.toJson<DateTime>(inicio),
      'minutos': serializer.toJson<int>(minutos),
    };
  }

  FilaSesion copyWith({
    String? id,
    DateTime? actualizadoEn,
    bool? borrado,
    Value<String?> asignaturaId = const Value.absent(),
    DateTime? inicio,
    int? minutos,
  }) => FilaSesion(
    id: id ?? this.id,
    actualizadoEn: actualizadoEn ?? this.actualizadoEn,
    borrado: borrado ?? this.borrado,
    asignaturaId: asignaturaId.present ? asignaturaId.value : this.asignaturaId,
    inicio: inicio ?? this.inicio,
    minutos: minutos ?? this.minutos,
  );
  FilaSesion copyWithCompanion(SesionesEstudioCompanion data) {
    return FilaSesion(
      id: data.id.present ? data.id.value : this.id,
      actualizadoEn: data.actualizadoEn.present
          ? data.actualizadoEn.value
          : this.actualizadoEn,
      borrado: data.borrado.present ? data.borrado.value : this.borrado,
      asignaturaId: data.asignaturaId.present
          ? data.asignaturaId.value
          : this.asignaturaId,
      inicio: data.inicio.present ? data.inicio.value : this.inicio,
      minutos: data.minutos.present ? data.minutos.value : this.minutos,
    );
  }

  @override
  String toString() {
    return (StringBuffer('FilaSesion(')
          ..write('id: $id, ')
          ..write('actualizadoEn: $actualizadoEn, ')
          ..write('borrado: $borrado, ')
          ..write('asignaturaId: $asignaturaId, ')
          ..write('inicio: $inicio, ')
          ..write('minutos: $minutos')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, actualizadoEn, borrado, asignaturaId, inicio, minutos);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is FilaSesion &&
          other.id == this.id &&
          other.actualizadoEn == this.actualizadoEn &&
          other.borrado == this.borrado &&
          other.asignaturaId == this.asignaturaId &&
          other.inicio == this.inicio &&
          other.minutos == this.minutos);
}

class SesionesEstudioCompanion extends UpdateCompanion<FilaSesion> {
  final Value<String> id;
  final Value<DateTime> actualizadoEn;
  final Value<bool> borrado;
  final Value<String?> asignaturaId;
  final Value<DateTime> inicio;
  final Value<int> minutos;
  final Value<int> rowid;
  const SesionesEstudioCompanion({
    this.id = const Value.absent(),
    this.actualizadoEn = const Value.absent(),
    this.borrado = const Value.absent(),
    this.asignaturaId = const Value.absent(),
    this.inicio = const Value.absent(),
    this.minutos = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SesionesEstudioCompanion.insert({
    required String id,
    this.actualizadoEn = const Value.absent(),
    this.borrado = const Value.absent(),
    this.asignaturaId = const Value.absent(),
    required DateTime inicio,
    required int minutos,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       inicio = Value(inicio),
       minutos = Value(minutos);
  static Insertable<FilaSesion> custom({
    Expression<String>? id,
    Expression<DateTime>? actualizadoEn,
    Expression<bool>? borrado,
    Expression<String>? asignaturaId,
    Expression<DateTime>? inicio,
    Expression<int>? minutos,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (actualizadoEn != null) 'actualizado_en': actualizadoEn,
      if (borrado != null) 'borrado': borrado,
      if (asignaturaId != null) 'asignatura_id': asignaturaId,
      if (inicio != null) 'inicio': inicio,
      if (minutos != null) 'minutos': minutos,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SesionesEstudioCompanion copyWith({
    Value<String>? id,
    Value<DateTime>? actualizadoEn,
    Value<bool>? borrado,
    Value<String?>? asignaturaId,
    Value<DateTime>? inicio,
    Value<int>? minutos,
    Value<int>? rowid,
  }) {
    return SesionesEstudioCompanion(
      id: id ?? this.id,
      actualizadoEn: actualizadoEn ?? this.actualizadoEn,
      borrado: borrado ?? this.borrado,
      asignaturaId: asignaturaId ?? this.asignaturaId,
      inicio: inicio ?? this.inicio,
      minutos: minutos ?? this.minutos,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (actualizadoEn.present) {
      map['actualizado_en'] = Variable<DateTime>(actualizadoEn.value);
    }
    if (borrado.present) {
      map['borrado'] = Variable<bool>(borrado.value);
    }
    if (asignaturaId.present) {
      map['asignatura_id'] = Variable<String>(asignaturaId.value);
    }
    if (inicio.present) {
      map['inicio'] = Variable<DateTime>(inicio.value);
    }
    if (minutos.present) {
      map['minutos'] = Variable<int>(minutos.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SesionesEstudioCompanion(')
          ..write('id: $id, ')
          ..write('actualizadoEn: $actualizadoEn, ')
          ..write('borrado: $borrado, ')
          ..write('asignaturaId: $asignaturaId, ')
          ..write('inicio: $inicio, ')
          ..write('minutos: $minutos, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $EntradasDiarioTable extends EntradasDiario
    with TableInfo<$EntradasDiarioTable, FilaDiario> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $EntradasDiarioTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _actualizadoEnMeta = const VerificationMeta(
    'actualizadoEn',
  );
  @override
  late final GeneratedColumn<DateTime> actualizadoEn =
      GeneratedColumn<DateTime>(
        'actualizado_en',
        aliasedName,
        false,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
        defaultValue: currentDateAndTime,
      );
  static const VerificationMeta _borradoMeta = const VerificationMeta(
    'borrado',
  );
  @override
  late final GeneratedColumn<bool> borrado = GeneratedColumn<bool>(
    'borrado',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("borrado" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _fechaMeta = const VerificationMeta('fecha');
  @override
  late final GeneratedColumn<DateTime> fecha = GeneratedColumn<DateTime>(
    'fecha',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _animoMeta = const VerificationMeta('animo');
  @override
  late final GeneratedColumn<int> animo = GeneratedColumn<int>(
    'animo',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _textoMeta = const VerificationMeta('texto');
  @override
  late final GeneratedColumn<String> texto = GeneratedColumn<String>(
    'texto',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    actualizadoEn,
    borrado,
    fecha,
    animo,
    texto,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'entradas_diario';
  @override
  VerificationContext validateIntegrity(
    Insertable<FilaDiario> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('actualizado_en')) {
      context.handle(
        _actualizadoEnMeta,
        actualizadoEn.isAcceptableOrUnknown(
          data['actualizado_en']!,
          _actualizadoEnMeta,
        ),
      );
    }
    if (data.containsKey('borrado')) {
      context.handle(
        _borradoMeta,
        borrado.isAcceptableOrUnknown(data['borrado']!, _borradoMeta),
      );
    }
    if (data.containsKey('fecha')) {
      context.handle(
        _fechaMeta,
        fecha.isAcceptableOrUnknown(data['fecha']!, _fechaMeta),
      );
    } else if (isInserting) {
      context.missing(_fechaMeta);
    }
    if (data.containsKey('animo')) {
      context.handle(
        _animoMeta,
        animo.isAcceptableOrUnknown(data['animo']!, _animoMeta),
      );
    }
    if (data.containsKey('texto')) {
      context.handle(
        _textoMeta,
        texto.isAcceptableOrUnknown(data['texto']!, _textoMeta),
      );
    } else if (isInserting) {
      context.missing(_textoMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  FilaDiario map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return FilaDiario(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      actualizadoEn: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}actualizado_en'],
      )!,
      borrado: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}borrado'],
      )!,
      fecha: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}fecha'],
      )!,
      animo: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}animo'],
      ),
      texto: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}texto'],
      )!,
    );
  }

  @override
  $EntradasDiarioTable createAlias(String alias) {
    return $EntradasDiarioTable(attachedDatabase, alias);
  }
}

class FilaDiario extends DataClass implements Insertable<FilaDiario> {
  final String id;
  final DateTime actualizadoEn;
  final bool borrado;
  final DateTime fecha;

  /// Cómo te sentiste: 1 (muy mal) … 5 (genial). Opcional.
  final int? animo;
  final String texto;
  const FilaDiario({
    required this.id,
    required this.actualizadoEn,
    required this.borrado,
    required this.fecha,
    this.animo,
    required this.texto,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['actualizado_en'] = Variable<DateTime>(actualizadoEn);
    map['borrado'] = Variable<bool>(borrado);
    map['fecha'] = Variable<DateTime>(fecha);
    if (!nullToAbsent || animo != null) {
      map['animo'] = Variable<int>(animo);
    }
    map['texto'] = Variable<String>(texto);
    return map;
  }

  EntradasDiarioCompanion toCompanion(bool nullToAbsent) {
    return EntradasDiarioCompanion(
      id: Value(id),
      actualizadoEn: Value(actualizadoEn),
      borrado: Value(borrado),
      fecha: Value(fecha),
      animo: animo == null && nullToAbsent
          ? const Value.absent()
          : Value(animo),
      texto: Value(texto),
    );
  }

  factory FilaDiario.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return FilaDiario(
      id: serializer.fromJson<String>(json['id']),
      actualizadoEn: serializer.fromJson<DateTime>(json['actualizadoEn']),
      borrado: serializer.fromJson<bool>(json['borrado']),
      fecha: serializer.fromJson<DateTime>(json['fecha']),
      animo: serializer.fromJson<int?>(json['animo']),
      texto: serializer.fromJson<String>(json['texto']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'actualizadoEn': serializer.toJson<DateTime>(actualizadoEn),
      'borrado': serializer.toJson<bool>(borrado),
      'fecha': serializer.toJson<DateTime>(fecha),
      'animo': serializer.toJson<int?>(animo),
      'texto': serializer.toJson<String>(texto),
    };
  }

  FilaDiario copyWith({
    String? id,
    DateTime? actualizadoEn,
    bool? borrado,
    DateTime? fecha,
    Value<int?> animo = const Value.absent(),
    String? texto,
  }) => FilaDiario(
    id: id ?? this.id,
    actualizadoEn: actualizadoEn ?? this.actualizadoEn,
    borrado: borrado ?? this.borrado,
    fecha: fecha ?? this.fecha,
    animo: animo.present ? animo.value : this.animo,
    texto: texto ?? this.texto,
  );
  FilaDiario copyWithCompanion(EntradasDiarioCompanion data) {
    return FilaDiario(
      id: data.id.present ? data.id.value : this.id,
      actualizadoEn: data.actualizadoEn.present
          ? data.actualizadoEn.value
          : this.actualizadoEn,
      borrado: data.borrado.present ? data.borrado.value : this.borrado,
      fecha: data.fecha.present ? data.fecha.value : this.fecha,
      animo: data.animo.present ? data.animo.value : this.animo,
      texto: data.texto.present ? data.texto.value : this.texto,
    );
  }

  @override
  String toString() {
    return (StringBuffer('FilaDiario(')
          ..write('id: $id, ')
          ..write('actualizadoEn: $actualizadoEn, ')
          ..write('borrado: $borrado, ')
          ..write('fecha: $fecha, ')
          ..write('animo: $animo, ')
          ..write('texto: $texto')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, actualizadoEn, borrado, fecha, animo, texto);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is FilaDiario &&
          other.id == this.id &&
          other.actualizadoEn == this.actualizadoEn &&
          other.borrado == this.borrado &&
          other.fecha == this.fecha &&
          other.animo == this.animo &&
          other.texto == this.texto);
}

class EntradasDiarioCompanion extends UpdateCompanion<FilaDiario> {
  final Value<String> id;
  final Value<DateTime> actualizadoEn;
  final Value<bool> borrado;
  final Value<DateTime> fecha;
  final Value<int?> animo;
  final Value<String> texto;
  final Value<int> rowid;
  const EntradasDiarioCompanion({
    this.id = const Value.absent(),
    this.actualizadoEn = const Value.absent(),
    this.borrado = const Value.absent(),
    this.fecha = const Value.absent(),
    this.animo = const Value.absent(),
    this.texto = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  EntradasDiarioCompanion.insert({
    required String id,
    this.actualizadoEn = const Value.absent(),
    this.borrado = const Value.absent(),
    required DateTime fecha,
    this.animo = const Value.absent(),
    required String texto,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       fecha = Value(fecha),
       texto = Value(texto);
  static Insertable<FilaDiario> custom({
    Expression<String>? id,
    Expression<DateTime>? actualizadoEn,
    Expression<bool>? borrado,
    Expression<DateTime>? fecha,
    Expression<int>? animo,
    Expression<String>? texto,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (actualizadoEn != null) 'actualizado_en': actualizadoEn,
      if (borrado != null) 'borrado': borrado,
      if (fecha != null) 'fecha': fecha,
      if (animo != null) 'animo': animo,
      if (texto != null) 'texto': texto,
      if (rowid != null) 'rowid': rowid,
    });
  }

  EntradasDiarioCompanion copyWith({
    Value<String>? id,
    Value<DateTime>? actualizadoEn,
    Value<bool>? borrado,
    Value<DateTime>? fecha,
    Value<int?>? animo,
    Value<String>? texto,
    Value<int>? rowid,
  }) {
    return EntradasDiarioCompanion(
      id: id ?? this.id,
      actualizadoEn: actualizadoEn ?? this.actualizadoEn,
      borrado: borrado ?? this.borrado,
      fecha: fecha ?? this.fecha,
      animo: animo ?? this.animo,
      texto: texto ?? this.texto,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (actualizadoEn.present) {
      map['actualizado_en'] = Variable<DateTime>(actualizadoEn.value);
    }
    if (borrado.present) {
      map['borrado'] = Variable<bool>(borrado.value);
    }
    if (fecha.present) {
      map['fecha'] = Variable<DateTime>(fecha.value);
    }
    if (animo.present) {
      map['animo'] = Variable<int>(animo.value);
    }
    if (texto.present) {
      map['texto'] = Variable<String>(texto.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('EntradasDiarioCompanion(')
          ..write('id: $id, ')
          ..write('actualizadoEn: $actualizadoEn, ')
          ..write('borrado: $borrado, ')
          ..write('fecha: $fecha, ')
          ..write('animo: $animo, ')
          ..write('texto: $texto, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LibrosTable extends Libros with TableInfo<$LibrosTable, FilaLibro> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LibrosTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _actualizadoEnMeta = const VerificationMeta(
    'actualizadoEn',
  );
  @override
  late final GeneratedColumn<DateTime> actualizadoEn =
      GeneratedColumn<DateTime>(
        'actualizado_en',
        aliasedName,
        false,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
        defaultValue: currentDateAndTime,
      );
  static const VerificationMeta _borradoMeta = const VerificationMeta(
    'borrado',
  );
  @override
  late final GeneratedColumn<bool> borrado = GeneratedColumn<bool>(
    'borrado',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("borrado" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _tituloMeta = const VerificationMeta('titulo');
  @override
  late final GeneratedColumn<String> titulo = GeneratedColumn<String>(
    'titulo',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _autorMeta = const VerificationMeta('autor');
  @override
  late final GeneratedColumn<String> autor = GeneratedColumn<String>(
    'autor',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _estadoMeta = const VerificationMeta('estado');
  @override
  late final GeneratedColumn<String> estado = GeneratedColumn<String>(
    'estado',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _paginasMeta = const VerificationMeta(
    'paginas',
  );
  @override
  late final GeneratedColumn<int> paginas = GeneratedColumn<int>(
    'paginas',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _paginaMeta = const VerificationMeta('pagina');
  @override
  late final GeneratedColumn<int> pagina = GeneratedColumn<int>(
    'pagina',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _valoracionMeta = const VerificationMeta(
    'valoracion',
  );
  @override
  late final GeneratedColumn<int> valoracion = GeneratedColumn<int>(
    'valoracion',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _notasMeta = const VerificationMeta('notas');
  @override
  late final GeneratedColumn<String> notas = GeneratedColumn<String>(
    'notas',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _inicioMeta = const VerificationMeta('inicio');
  @override
  late final GeneratedColumn<DateTime> inicio = GeneratedColumn<DateTime>(
    'inicio',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _finMeta = const VerificationMeta('fin');
  @override
  late final GeneratedColumn<DateTime> fin = GeneratedColumn<DateTime>(
    'fin',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    actualizadoEn,
    borrado,
    titulo,
    autor,
    estado,
    paginas,
    pagina,
    valoracion,
    notas,
    inicio,
    fin,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'libros';
  @override
  VerificationContext validateIntegrity(
    Insertable<FilaLibro> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('actualizado_en')) {
      context.handle(
        _actualizadoEnMeta,
        actualizadoEn.isAcceptableOrUnknown(
          data['actualizado_en']!,
          _actualizadoEnMeta,
        ),
      );
    }
    if (data.containsKey('borrado')) {
      context.handle(
        _borradoMeta,
        borrado.isAcceptableOrUnknown(data['borrado']!, _borradoMeta),
      );
    }
    if (data.containsKey('titulo')) {
      context.handle(
        _tituloMeta,
        titulo.isAcceptableOrUnknown(data['titulo']!, _tituloMeta),
      );
    } else if (isInserting) {
      context.missing(_tituloMeta);
    }
    if (data.containsKey('autor')) {
      context.handle(
        _autorMeta,
        autor.isAcceptableOrUnknown(data['autor']!, _autorMeta),
      );
    }
    if (data.containsKey('estado')) {
      context.handle(
        _estadoMeta,
        estado.isAcceptableOrUnknown(data['estado']!, _estadoMeta),
      );
    } else if (isInserting) {
      context.missing(_estadoMeta);
    }
    if (data.containsKey('paginas')) {
      context.handle(
        _paginasMeta,
        paginas.isAcceptableOrUnknown(data['paginas']!, _paginasMeta),
      );
    }
    if (data.containsKey('pagina')) {
      context.handle(
        _paginaMeta,
        pagina.isAcceptableOrUnknown(data['pagina']!, _paginaMeta),
      );
    }
    if (data.containsKey('valoracion')) {
      context.handle(
        _valoracionMeta,
        valoracion.isAcceptableOrUnknown(data['valoracion']!, _valoracionMeta),
      );
    }
    if (data.containsKey('notas')) {
      context.handle(
        _notasMeta,
        notas.isAcceptableOrUnknown(data['notas']!, _notasMeta),
      );
    }
    if (data.containsKey('inicio')) {
      context.handle(
        _inicioMeta,
        inicio.isAcceptableOrUnknown(data['inicio']!, _inicioMeta),
      );
    }
    if (data.containsKey('fin')) {
      context.handle(
        _finMeta,
        fin.isAcceptableOrUnknown(data['fin']!, _finMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  FilaLibro map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return FilaLibro(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      actualizadoEn: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}actualizado_en'],
      )!,
      borrado: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}borrado'],
      )!,
      titulo: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}titulo'],
      )!,
      autor: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}autor'],
      ),
      estado: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}estado'],
      )!,
      paginas: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}paginas'],
      ),
      pagina: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}pagina'],
      )!,
      valoracion: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}valoracion'],
      ),
      notas: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}notas'],
      ),
      inicio: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}inicio'],
      ),
      fin: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}fin'],
      ),
    );
  }

  @override
  $LibrosTable createAlias(String alias) {
    return $LibrosTable(attachedDatabase, alias);
  }
}

class FilaLibro extends DataClass implements Insertable<FilaLibro> {
  final String id;
  final DateTime actualizadoEn;
  final bool borrado;
  final String titulo;
  final String? autor;

  /// leyendo, terminado o pendiente.
  final String estado;
  final int? paginas;
  final int pagina;

  /// 1 … 5 estrellas (al terminarlo).
  final int? valoracion;
  final String? notas;
  final DateTime? inicio;
  final DateTime? fin;
  const FilaLibro({
    required this.id,
    required this.actualizadoEn,
    required this.borrado,
    required this.titulo,
    this.autor,
    required this.estado,
    this.paginas,
    required this.pagina,
    this.valoracion,
    this.notas,
    this.inicio,
    this.fin,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['actualizado_en'] = Variable<DateTime>(actualizadoEn);
    map['borrado'] = Variable<bool>(borrado);
    map['titulo'] = Variable<String>(titulo);
    if (!nullToAbsent || autor != null) {
      map['autor'] = Variable<String>(autor);
    }
    map['estado'] = Variable<String>(estado);
    if (!nullToAbsent || paginas != null) {
      map['paginas'] = Variable<int>(paginas);
    }
    map['pagina'] = Variable<int>(pagina);
    if (!nullToAbsent || valoracion != null) {
      map['valoracion'] = Variable<int>(valoracion);
    }
    if (!nullToAbsent || notas != null) {
      map['notas'] = Variable<String>(notas);
    }
    if (!nullToAbsent || inicio != null) {
      map['inicio'] = Variable<DateTime>(inicio);
    }
    if (!nullToAbsent || fin != null) {
      map['fin'] = Variable<DateTime>(fin);
    }
    return map;
  }

  LibrosCompanion toCompanion(bool nullToAbsent) {
    return LibrosCompanion(
      id: Value(id),
      actualizadoEn: Value(actualizadoEn),
      borrado: Value(borrado),
      titulo: Value(titulo),
      autor: autor == null && nullToAbsent
          ? const Value.absent()
          : Value(autor),
      estado: Value(estado),
      paginas: paginas == null && nullToAbsent
          ? const Value.absent()
          : Value(paginas),
      pagina: Value(pagina),
      valoracion: valoracion == null && nullToAbsent
          ? const Value.absent()
          : Value(valoracion),
      notas: notas == null && nullToAbsent
          ? const Value.absent()
          : Value(notas),
      inicio: inicio == null && nullToAbsent
          ? const Value.absent()
          : Value(inicio),
      fin: fin == null && nullToAbsent ? const Value.absent() : Value(fin),
    );
  }

  factory FilaLibro.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return FilaLibro(
      id: serializer.fromJson<String>(json['id']),
      actualizadoEn: serializer.fromJson<DateTime>(json['actualizadoEn']),
      borrado: serializer.fromJson<bool>(json['borrado']),
      titulo: serializer.fromJson<String>(json['titulo']),
      autor: serializer.fromJson<String?>(json['autor']),
      estado: serializer.fromJson<String>(json['estado']),
      paginas: serializer.fromJson<int?>(json['paginas']),
      pagina: serializer.fromJson<int>(json['pagina']),
      valoracion: serializer.fromJson<int?>(json['valoracion']),
      notas: serializer.fromJson<String?>(json['notas']),
      inicio: serializer.fromJson<DateTime?>(json['inicio']),
      fin: serializer.fromJson<DateTime?>(json['fin']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'actualizadoEn': serializer.toJson<DateTime>(actualizadoEn),
      'borrado': serializer.toJson<bool>(borrado),
      'titulo': serializer.toJson<String>(titulo),
      'autor': serializer.toJson<String?>(autor),
      'estado': serializer.toJson<String>(estado),
      'paginas': serializer.toJson<int?>(paginas),
      'pagina': serializer.toJson<int>(pagina),
      'valoracion': serializer.toJson<int?>(valoracion),
      'notas': serializer.toJson<String?>(notas),
      'inicio': serializer.toJson<DateTime?>(inicio),
      'fin': serializer.toJson<DateTime?>(fin),
    };
  }

  FilaLibro copyWith({
    String? id,
    DateTime? actualizadoEn,
    bool? borrado,
    String? titulo,
    Value<String?> autor = const Value.absent(),
    String? estado,
    Value<int?> paginas = const Value.absent(),
    int? pagina,
    Value<int?> valoracion = const Value.absent(),
    Value<String?> notas = const Value.absent(),
    Value<DateTime?> inicio = const Value.absent(),
    Value<DateTime?> fin = const Value.absent(),
  }) => FilaLibro(
    id: id ?? this.id,
    actualizadoEn: actualizadoEn ?? this.actualizadoEn,
    borrado: borrado ?? this.borrado,
    titulo: titulo ?? this.titulo,
    autor: autor.present ? autor.value : this.autor,
    estado: estado ?? this.estado,
    paginas: paginas.present ? paginas.value : this.paginas,
    pagina: pagina ?? this.pagina,
    valoracion: valoracion.present ? valoracion.value : this.valoracion,
    notas: notas.present ? notas.value : this.notas,
    inicio: inicio.present ? inicio.value : this.inicio,
    fin: fin.present ? fin.value : this.fin,
  );
  FilaLibro copyWithCompanion(LibrosCompanion data) {
    return FilaLibro(
      id: data.id.present ? data.id.value : this.id,
      actualizadoEn: data.actualizadoEn.present
          ? data.actualizadoEn.value
          : this.actualizadoEn,
      borrado: data.borrado.present ? data.borrado.value : this.borrado,
      titulo: data.titulo.present ? data.titulo.value : this.titulo,
      autor: data.autor.present ? data.autor.value : this.autor,
      estado: data.estado.present ? data.estado.value : this.estado,
      paginas: data.paginas.present ? data.paginas.value : this.paginas,
      pagina: data.pagina.present ? data.pagina.value : this.pagina,
      valoracion: data.valoracion.present
          ? data.valoracion.value
          : this.valoracion,
      notas: data.notas.present ? data.notas.value : this.notas,
      inicio: data.inicio.present ? data.inicio.value : this.inicio,
      fin: data.fin.present ? data.fin.value : this.fin,
    );
  }

  @override
  String toString() {
    return (StringBuffer('FilaLibro(')
          ..write('id: $id, ')
          ..write('actualizadoEn: $actualizadoEn, ')
          ..write('borrado: $borrado, ')
          ..write('titulo: $titulo, ')
          ..write('autor: $autor, ')
          ..write('estado: $estado, ')
          ..write('paginas: $paginas, ')
          ..write('pagina: $pagina, ')
          ..write('valoracion: $valoracion, ')
          ..write('notas: $notas, ')
          ..write('inicio: $inicio, ')
          ..write('fin: $fin')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    actualizadoEn,
    borrado,
    titulo,
    autor,
    estado,
    paginas,
    pagina,
    valoracion,
    notas,
    inicio,
    fin,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is FilaLibro &&
          other.id == this.id &&
          other.actualizadoEn == this.actualizadoEn &&
          other.borrado == this.borrado &&
          other.titulo == this.titulo &&
          other.autor == this.autor &&
          other.estado == this.estado &&
          other.paginas == this.paginas &&
          other.pagina == this.pagina &&
          other.valoracion == this.valoracion &&
          other.notas == this.notas &&
          other.inicio == this.inicio &&
          other.fin == this.fin);
}

class LibrosCompanion extends UpdateCompanion<FilaLibro> {
  final Value<String> id;
  final Value<DateTime> actualizadoEn;
  final Value<bool> borrado;
  final Value<String> titulo;
  final Value<String?> autor;
  final Value<String> estado;
  final Value<int?> paginas;
  final Value<int> pagina;
  final Value<int?> valoracion;
  final Value<String?> notas;
  final Value<DateTime?> inicio;
  final Value<DateTime?> fin;
  final Value<int> rowid;
  const LibrosCompanion({
    this.id = const Value.absent(),
    this.actualizadoEn = const Value.absent(),
    this.borrado = const Value.absent(),
    this.titulo = const Value.absent(),
    this.autor = const Value.absent(),
    this.estado = const Value.absent(),
    this.paginas = const Value.absent(),
    this.pagina = const Value.absent(),
    this.valoracion = const Value.absent(),
    this.notas = const Value.absent(),
    this.inicio = const Value.absent(),
    this.fin = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LibrosCompanion.insert({
    required String id,
    this.actualizadoEn = const Value.absent(),
    this.borrado = const Value.absent(),
    required String titulo,
    this.autor = const Value.absent(),
    required String estado,
    this.paginas = const Value.absent(),
    this.pagina = const Value.absent(),
    this.valoracion = const Value.absent(),
    this.notas = const Value.absent(),
    this.inicio = const Value.absent(),
    this.fin = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       titulo = Value(titulo),
       estado = Value(estado);
  static Insertable<FilaLibro> custom({
    Expression<String>? id,
    Expression<DateTime>? actualizadoEn,
    Expression<bool>? borrado,
    Expression<String>? titulo,
    Expression<String>? autor,
    Expression<String>? estado,
    Expression<int>? paginas,
    Expression<int>? pagina,
    Expression<int>? valoracion,
    Expression<String>? notas,
    Expression<DateTime>? inicio,
    Expression<DateTime>? fin,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (actualizadoEn != null) 'actualizado_en': actualizadoEn,
      if (borrado != null) 'borrado': borrado,
      if (titulo != null) 'titulo': titulo,
      if (autor != null) 'autor': autor,
      if (estado != null) 'estado': estado,
      if (paginas != null) 'paginas': paginas,
      if (pagina != null) 'pagina': pagina,
      if (valoracion != null) 'valoracion': valoracion,
      if (notas != null) 'notas': notas,
      if (inicio != null) 'inicio': inicio,
      if (fin != null) 'fin': fin,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LibrosCompanion copyWith({
    Value<String>? id,
    Value<DateTime>? actualizadoEn,
    Value<bool>? borrado,
    Value<String>? titulo,
    Value<String?>? autor,
    Value<String>? estado,
    Value<int?>? paginas,
    Value<int>? pagina,
    Value<int?>? valoracion,
    Value<String?>? notas,
    Value<DateTime?>? inicio,
    Value<DateTime?>? fin,
    Value<int>? rowid,
  }) {
    return LibrosCompanion(
      id: id ?? this.id,
      actualizadoEn: actualizadoEn ?? this.actualizadoEn,
      borrado: borrado ?? this.borrado,
      titulo: titulo ?? this.titulo,
      autor: autor ?? this.autor,
      estado: estado ?? this.estado,
      paginas: paginas ?? this.paginas,
      pagina: pagina ?? this.pagina,
      valoracion: valoracion ?? this.valoracion,
      notas: notas ?? this.notas,
      inicio: inicio ?? this.inicio,
      fin: fin ?? this.fin,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (actualizadoEn.present) {
      map['actualizado_en'] = Variable<DateTime>(actualizadoEn.value);
    }
    if (borrado.present) {
      map['borrado'] = Variable<bool>(borrado.value);
    }
    if (titulo.present) {
      map['titulo'] = Variable<String>(titulo.value);
    }
    if (autor.present) {
      map['autor'] = Variable<String>(autor.value);
    }
    if (estado.present) {
      map['estado'] = Variable<String>(estado.value);
    }
    if (paginas.present) {
      map['paginas'] = Variable<int>(paginas.value);
    }
    if (pagina.present) {
      map['pagina'] = Variable<int>(pagina.value);
    }
    if (valoracion.present) {
      map['valoracion'] = Variable<int>(valoracion.value);
    }
    if (notas.present) {
      map['notas'] = Variable<String>(notas.value);
    }
    if (inicio.present) {
      map['inicio'] = Variable<DateTime>(inicio.value);
    }
    if (fin.present) {
      map['fin'] = Variable<DateTime>(fin.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LibrosCompanion(')
          ..write('id: $id, ')
          ..write('actualizadoEn: $actualizadoEn, ')
          ..write('borrado: $borrado, ')
          ..write('titulo: $titulo, ')
          ..write('autor: $autor, ')
          ..write('estado: $estado, ')
          ..write('paginas: $paginas, ')
          ..write('pagina: $pagina, ')
          ..write('valoracion: $valoracion, ')
          ..write('notas: $notas, ')
          ..write('inicio: $inicio, ')
          ..write('fin: $fin, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $MetasTable extends Metas with TableInfo<$MetasTable, FilaMeta> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MetasTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _actualizadoEnMeta = const VerificationMeta(
    'actualizadoEn',
  );
  @override
  late final GeneratedColumn<DateTime> actualizadoEn =
      GeneratedColumn<DateTime>(
        'actualizado_en',
        aliasedName,
        false,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
        defaultValue: currentDateAndTime,
      );
  static const VerificationMeta _borradoMeta = const VerificationMeta(
    'borrado',
  );
  @override
  late final GeneratedColumn<bool> borrado = GeneratedColumn<bool>(
    'borrado',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("borrado" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _tituloMeta = const VerificationMeta('titulo');
  @override
  late final GeneratedColumn<String> titulo = GeneratedColumn<String>(
    'titulo',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _descripcionMeta = const VerificationMeta(
    'descripcion',
  );
  @override
  late final GeneratedColumn<String> descripcion = GeneratedColumn<String>(
    'descripcion',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _fechaLimiteMeta = const VerificationMeta(
    'fechaLimite',
  );
  @override
  late final GeneratedColumn<DateTime> fechaLimite = GeneratedColumn<DateTime>(
    'fecha_limite',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _conseguidaMeta = const VerificationMeta(
    'conseguida',
  );
  @override
  late final GeneratedColumn<bool> conseguida = GeneratedColumn<bool>(
    'conseguida',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("conseguida" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _pasosMeta = const VerificationMeta('pasos');
  @override
  late final GeneratedColumn<String> pasos = GeneratedColumn<String>(
    'pasos',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('[]'),
  );
  static const VerificationMeta _creadaEnMeta = const VerificationMeta(
    'creadaEn',
  );
  @override
  late final GeneratedColumn<DateTime> creadaEn = GeneratedColumn<DateTime>(
    'creada_en',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    actualizadoEn,
    borrado,
    titulo,
    descripcion,
    fechaLimite,
    conseguida,
    pasos,
    creadaEn,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'metas';
  @override
  VerificationContext validateIntegrity(
    Insertable<FilaMeta> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('actualizado_en')) {
      context.handle(
        _actualizadoEnMeta,
        actualizadoEn.isAcceptableOrUnknown(
          data['actualizado_en']!,
          _actualizadoEnMeta,
        ),
      );
    }
    if (data.containsKey('borrado')) {
      context.handle(
        _borradoMeta,
        borrado.isAcceptableOrUnknown(data['borrado']!, _borradoMeta),
      );
    }
    if (data.containsKey('titulo')) {
      context.handle(
        _tituloMeta,
        titulo.isAcceptableOrUnknown(data['titulo']!, _tituloMeta),
      );
    } else if (isInserting) {
      context.missing(_tituloMeta);
    }
    if (data.containsKey('descripcion')) {
      context.handle(
        _descripcionMeta,
        descripcion.isAcceptableOrUnknown(
          data['descripcion']!,
          _descripcionMeta,
        ),
      );
    }
    if (data.containsKey('fecha_limite')) {
      context.handle(
        _fechaLimiteMeta,
        fechaLimite.isAcceptableOrUnknown(
          data['fecha_limite']!,
          _fechaLimiteMeta,
        ),
      );
    }
    if (data.containsKey('conseguida')) {
      context.handle(
        _conseguidaMeta,
        conseguida.isAcceptableOrUnknown(data['conseguida']!, _conseguidaMeta),
      );
    }
    if (data.containsKey('pasos')) {
      context.handle(
        _pasosMeta,
        pasos.isAcceptableOrUnknown(data['pasos']!, _pasosMeta),
      );
    }
    if (data.containsKey('creada_en')) {
      context.handle(
        _creadaEnMeta,
        creadaEn.isAcceptableOrUnknown(data['creada_en']!, _creadaEnMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  FilaMeta map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return FilaMeta(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      actualizadoEn: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}actualizado_en'],
      )!,
      borrado: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}borrado'],
      )!,
      titulo: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}titulo'],
      )!,
      descripcion: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}descripcion'],
      ),
      fechaLimite: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}fecha_limite'],
      ),
      conseguida: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}conseguida'],
      )!,
      pasos: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}pasos'],
      )!,
      creadaEn: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}creada_en'],
      )!,
    );
  }

  @override
  $MetasTable createAlias(String alias) {
    return $MetasTable(attachedDatabase, alias);
  }
}

class FilaMeta extends DataClass implements Insertable<FilaMeta> {
  final String id;
  final DateTime actualizadoEn;
  final bool borrado;
  final String titulo;
  final String? descripcion;
  final DateTime? fechaLimite;
  final bool conseguida;

  /// Pasos en JSON: [{"texto": "...", "hecho": false}, ...].
  final String pasos;
  final DateTime creadaEn;
  const FilaMeta({
    required this.id,
    required this.actualizadoEn,
    required this.borrado,
    required this.titulo,
    this.descripcion,
    this.fechaLimite,
    required this.conseguida,
    required this.pasos,
    required this.creadaEn,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['actualizado_en'] = Variable<DateTime>(actualizadoEn);
    map['borrado'] = Variable<bool>(borrado);
    map['titulo'] = Variable<String>(titulo);
    if (!nullToAbsent || descripcion != null) {
      map['descripcion'] = Variable<String>(descripcion);
    }
    if (!nullToAbsent || fechaLimite != null) {
      map['fecha_limite'] = Variable<DateTime>(fechaLimite);
    }
    map['conseguida'] = Variable<bool>(conseguida);
    map['pasos'] = Variable<String>(pasos);
    map['creada_en'] = Variable<DateTime>(creadaEn);
    return map;
  }

  MetasCompanion toCompanion(bool nullToAbsent) {
    return MetasCompanion(
      id: Value(id),
      actualizadoEn: Value(actualizadoEn),
      borrado: Value(borrado),
      titulo: Value(titulo),
      descripcion: descripcion == null && nullToAbsent
          ? const Value.absent()
          : Value(descripcion),
      fechaLimite: fechaLimite == null && nullToAbsent
          ? const Value.absent()
          : Value(fechaLimite),
      conseguida: Value(conseguida),
      pasos: Value(pasos),
      creadaEn: Value(creadaEn),
    );
  }

  factory FilaMeta.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return FilaMeta(
      id: serializer.fromJson<String>(json['id']),
      actualizadoEn: serializer.fromJson<DateTime>(json['actualizadoEn']),
      borrado: serializer.fromJson<bool>(json['borrado']),
      titulo: serializer.fromJson<String>(json['titulo']),
      descripcion: serializer.fromJson<String?>(json['descripcion']),
      fechaLimite: serializer.fromJson<DateTime?>(json['fechaLimite']),
      conseguida: serializer.fromJson<bool>(json['conseguida']),
      pasos: serializer.fromJson<String>(json['pasos']),
      creadaEn: serializer.fromJson<DateTime>(json['creadaEn']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'actualizadoEn': serializer.toJson<DateTime>(actualizadoEn),
      'borrado': serializer.toJson<bool>(borrado),
      'titulo': serializer.toJson<String>(titulo),
      'descripcion': serializer.toJson<String?>(descripcion),
      'fechaLimite': serializer.toJson<DateTime?>(fechaLimite),
      'conseguida': serializer.toJson<bool>(conseguida),
      'pasos': serializer.toJson<String>(pasos),
      'creadaEn': serializer.toJson<DateTime>(creadaEn),
    };
  }

  FilaMeta copyWith({
    String? id,
    DateTime? actualizadoEn,
    bool? borrado,
    String? titulo,
    Value<String?> descripcion = const Value.absent(),
    Value<DateTime?> fechaLimite = const Value.absent(),
    bool? conseguida,
    String? pasos,
    DateTime? creadaEn,
  }) => FilaMeta(
    id: id ?? this.id,
    actualizadoEn: actualizadoEn ?? this.actualizadoEn,
    borrado: borrado ?? this.borrado,
    titulo: titulo ?? this.titulo,
    descripcion: descripcion.present ? descripcion.value : this.descripcion,
    fechaLimite: fechaLimite.present ? fechaLimite.value : this.fechaLimite,
    conseguida: conseguida ?? this.conseguida,
    pasos: pasos ?? this.pasos,
    creadaEn: creadaEn ?? this.creadaEn,
  );
  FilaMeta copyWithCompanion(MetasCompanion data) {
    return FilaMeta(
      id: data.id.present ? data.id.value : this.id,
      actualizadoEn: data.actualizadoEn.present
          ? data.actualizadoEn.value
          : this.actualizadoEn,
      borrado: data.borrado.present ? data.borrado.value : this.borrado,
      titulo: data.titulo.present ? data.titulo.value : this.titulo,
      descripcion: data.descripcion.present
          ? data.descripcion.value
          : this.descripcion,
      fechaLimite: data.fechaLimite.present
          ? data.fechaLimite.value
          : this.fechaLimite,
      conseguida: data.conseguida.present
          ? data.conseguida.value
          : this.conseguida,
      pasos: data.pasos.present ? data.pasos.value : this.pasos,
      creadaEn: data.creadaEn.present ? data.creadaEn.value : this.creadaEn,
    );
  }

  @override
  String toString() {
    return (StringBuffer('FilaMeta(')
          ..write('id: $id, ')
          ..write('actualizadoEn: $actualizadoEn, ')
          ..write('borrado: $borrado, ')
          ..write('titulo: $titulo, ')
          ..write('descripcion: $descripcion, ')
          ..write('fechaLimite: $fechaLimite, ')
          ..write('conseguida: $conseguida, ')
          ..write('pasos: $pasos, ')
          ..write('creadaEn: $creadaEn')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    actualizadoEn,
    borrado,
    titulo,
    descripcion,
    fechaLimite,
    conseguida,
    pasos,
    creadaEn,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is FilaMeta &&
          other.id == this.id &&
          other.actualizadoEn == this.actualizadoEn &&
          other.borrado == this.borrado &&
          other.titulo == this.titulo &&
          other.descripcion == this.descripcion &&
          other.fechaLimite == this.fechaLimite &&
          other.conseguida == this.conseguida &&
          other.pasos == this.pasos &&
          other.creadaEn == this.creadaEn);
}

class MetasCompanion extends UpdateCompanion<FilaMeta> {
  final Value<String> id;
  final Value<DateTime> actualizadoEn;
  final Value<bool> borrado;
  final Value<String> titulo;
  final Value<String?> descripcion;
  final Value<DateTime?> fechaLimite;
  final Value<bool> conseguida;
  final Value<String> pasos;
  final Value<DateTime> creadaEn;
  final Value<int> rowid;
  const MetasCompanion({
    this.id = const Value.absent(),
    this.actualizadoEn = const Value.absent(),
    this.borrado = const Value.absent(),
    this.titulo = const Value.absent(),
    this.descripcion = const Value.absent(),
    this.fechaLimite = const Value.absent(),
    this.conseguida = const Value.absent(),
    this.pasos = const Value.absent(),
    this.creadaEn = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MetasCompanion.insert({
    required String id,
    this.actualizadoEn = const Value.absent(),
    this.borrado = const Value.absent(),
    required String titulo,
    this.descripcion = const Value.absent(),
    this.fechaLimite = const Value.absent(),
    this.conseguida = const Value.absent(),
    this.pasos = const Value.absent(),
    this.creadaEn = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       titulo = Value(titulo);
  static Insertable<FilaMeta> custom({
    Expression<String>? id,
    Expression<DateTime>? actualizadoEn,
    Expression<bool>? borrado,
    Expression<String>? titulo,
    Expression<String>? descripcion,
    Expression<DateTime>? fechaLimite,
    Expression<bool>? conseguida,
    Expression<String>? pasos,
    Expression<DateTime>? creadaEn,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (actualizadoEn != null) 'actualizado_en': actualizadoEn,
      if (borrado != null) 'borrado': borrado,
      if (titulo != null) 'titulo': titulo,
      if (descripcion != null) 'descripcion': descripcion,
      if (fechaLimite != null) 'fecha_limite': fechaLimite,
      if (conseguida != null) 'conseguida': conseguida,
      if (pasos != null) 'pasos': pasos,
      if (creadaEn != null) 'creada_en': creadaEn,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MetasCompanion copyWith({
    Value<String>? id,
    Value<DateTime>? actualizadoEn,
    Value<bool>? borrado,
    Value<String>? titulo,
    Value<String?>? descripcion,
    Value<DateTime?>? fechaLimite,
    Value<bool>? conseguida,
    Value<String>? pasos,
    Value<DateTime>? creadaEn,
    Value<int>? rowid,
  }) {
    return MetasCompanion(
      id: id ?? this.id,
      actualizadoEn: actualizadoEn ?? this.actualizadoEn,
      borrado: borrado ?? this.borrado,
      titulo: titulo ?? this.titulo,
      descripcion: descripcion ?? this.descripcion,
      fechaLimite: fechaLimite ?? this.fechaLimite,
      conseguida: conseguida ?? this.conseguida,
      pasos: pasos ?? this.pasos,
      creadaEn: creadaEn ?? this.creadaEn,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (actualizadoEn.present) {
      map['actualizado_en'] = Variable<DateTime>(actualizadoEn.value);
    }
    if (borrado.present) {
      map['borrado'] = Variable<bool>(borrado.value);
    }
    if (titulo.present) {
      map['titulo'] = Variable<String>(titulo.value);
    }
    if (descripcion.present) {
      map['descripcion'] = Variable<String>(descripcion.value);
    }
    if (fechaLimite.present) {
      map['fecha_limite'] = Variable<DateTime>(fechaLimite.value);
    }
    if (conseguida.present) {
      map['conseguida'] = Variable<bool>(conseguida.value);
    }
    if (pasos.present) {
      map['pasos'] = Variable<String>(pasos.value);
    }
    if (creadaEn.present) {
      map['creada_en'] = Variable<DateTime>(creadaEn.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MetasCompanion(')
          ..write('id: $id, ')
          ..write('actualizadoEn: $actualizadoEn, ')
          ..write('borrado: $borrado, ')
          ..write('titulo: $titulo, ')
          ..write('descripcion: $descripcion, ')
          ..write('fechaLimite: $fechaLimite, ')
          ..write('conseguida: $conseguida, ')
          ..write('pasos: $pasos, ')
          ..write('creadaEn: $creadaEn, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $TemasTable extends Temas with TableInfo<$TemasTable, FilaTema> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TemasTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _actualizadoEnMeta = const VerificationMeta(
    'actualizadoEn',
  );
  @override
  late final GeneratedColumn<DateTime> actualizadoEn =
      GeneratedColumn<DateTime>(
        'actualizado_en',
        aliasedName,
        false,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
        defaultValue: currentDateAndTime,
      );
  static const VerificationMeta _borradoMeta = const VerificationMeta(
    'borrado',
  );
  @override
  late final GeneratedColumn<bool> borrado = GeneratedColumn<bool>(
    'borrado',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("borrado" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _asignaturaIdMeta = const VerificationMeta(
    'asignaturaId',
  );
  @override
  late final GeneratedColumn<String> asignaturaId = GeneratedColumn<String>(
    'asignatura_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _carpetaIdMeta = const VerificationMeta(
    'carpetaId',
  );
  @override
  late final GeneratedColumn<String> carpetaId = GeneratedColumn<String>(
    'carpeta_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _tituloMeta = const VerificationMeta('titulo');
  @override
  late final GeneratedColumn<String> titulo = GeneratedColumn<String>(
    'titulo',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _ordenMeta = const VerificationMeta('orden');
  @override
  late final GeneratedColumn<int> orden = GeneratedColumn<int>(
    'orden',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _estadoMeta = const VerificationMeta('estado');
  @override
  late final GeneratedColumn<String> estado = GeneratedColumn<String>(
    'estado',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('pendiente'),
  );
  static const VerificationMeta _estudiadoEnMeta = const VerificationMeta(
    'estudiadoEn',
  );
  @override
  late final GeneratedColumn<DateTime> estudiadoEn = GeneratedColumn<DateTime>(
    'estudiado_en',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _repasosHechosMeta = const VerificationMeta(
    'repasosHechos',
  );
  @override
  late final GeneratedColumn<int> repasosHechos = GeneratedColumn<int>(
    'repasos_hechos',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _proximoRepasoMeta = const VerificationMeta(
    'proximoRepaso',
  );
  @override
  late final GeneratedColumn<DateTime> proximoRepaso =
      GeneratedColumn<DateTime>(
        'proximo_repaso',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    actualizadoEn,
    borrado,
    asignaturaId,
    carpetaId,
    titulo,
    orden,
    estado,
    estudiadoEn,
    repasosHechos,
    proximoRepaso,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'temas';
  @override
  VerificationContext validateIntegrity(
    Insertable<FilaTema> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('actualizado_en')) {
      context.handle(
        _actualizadoEnMeta,
        actualizadoEn.isAcceptableOrUnknown(
          data['actualizado_en']!,
          _actualizadoEnMeta,
        ),
      );
    }
    if (data.containsKey('borrado')) {
      context.handle(
        _borradoMeta,
        borrado.isAcceptableOrUnknown(data['borrado']!, _borradoMeta),
      );
    }
    if (data.containsKey('asignatura_id')) {
      context.handle(
        _asignaturaIdMeta,
        asignaturaId.isAcceptableOrUnknown(
          data['asignatura_id']!,
          _asignaturaIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_asignaturaIdMeta);
    }
    if (data.containsKey('carpeta_id')) {
      context.handle(
        _carpetaIdMeta,
        carpetaId.isAcceptableOrUnknown(data['carpeta_id']!, _carpetaIdMeta),
      );
    }
    if (data.containsKey('titulo')) {
      context.handle(
        _tituloMeta,
        titulo.isAcceptableOrUnknown(data['titulo']!, _tituloMeta),
      );
    } else if (isInserting) {
      context.missing(_tituloMeta);
    }
    if (data.containsKey('orden')) {
      context.handle(
        _ordenMeta,
        orden.isAcceptableOrUnknown(data['orden']!, _ordenMeta),
      );
    }
    if (data.containsKey('estado')) {
      context.handle(
        _estadoMeta,
        estado.isAcceptableOrUnknown(data['estado']!, _estadoMeta),
      );
    }
    if (data.containsKey('estudiado_en')) {
      context.handle(
        _estudiadoEnMeta,
        estudiadoEn.isAcceptableOrUnknown(
          data['estudiado_en']!,
          _estudiadoEnMeta,
        ),
      );
    }
    if (data.containsKey('repasos_hechos')) {
      context.handle(
        _repasosHechosMeta,
        repasosHechos.isAcceptableOrUnknown(
          data['repasos_hechos']!,
          _repasosHechosMeta,
        ),
      );
    }
    if (data.containsKey('proximo_repaso')) {
      context.handle(
        _proximoRepasoMeta,
        proximoRepaso.isAcceptableOrUnknown(
          data['proximo_repaso']!,
          _proximoRepasoMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  FilaTema map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return FilaTema(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      actualizadoEn: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}actualizado_en'],
      )!,
      borrado: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}borrado'],
      )!,
      asignaturaId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}asignatura_id'],
      )!,
      carpetaId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}carpeta_id'],
      ),
      titulo: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}titulo'],
      )!,
      orden: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}orden'],
      )!,
      estado: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}estado'],
      )!,
      estudiadoEn: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}estudiado_en'],
      ),
      repasosHechos: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}repasos_hechos'],
      )!,
      proximoRepaso: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}proximo_repaso'],
      ),
    );
  }

  @override
  $TemasTable createAlias(String alias) {
    return $TemasTable(attachedDatabase, alias);
  }
}

class FilaTema extends DataClass implements Insertable<FilaTema> {
  final String id;
  final DateTime actualizadoEn;
  final bool borrado;
  final String asignaturaId;

  /// Bloque o carpeta donde está (null = suelto en la asignatura).
  final String? carpetaId;
  final String titulo;
  final int orden;

  /// pendiente, estudiado o repasado.
  final String estado;

  /// Día en que se estudió (de él salen los repasos: +1, +3 y +7 días).
  final DateTime? estudiadoEn;
  final int repasosHechos;

  /// Día del próximo repaso (null si no toca ninguno).
  final DateTime? proximoRepaso;
  const FilaTema({
    required this.id,
    required this.actualizadoEn,
    required this.borrado,
    required this.asignaturaId,
    this.carpetaId,
    required this.titulo,
    required this.orden,
    required this.estado,
    this.estudiadoEn,
    required this.repasosHechos,
    this.proximoRepaso,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['actualizado_en'] = Variable<DateTime>(actualizadoEn);
    map['borrado'] = Variable<bool>(borrado);
    map['asignatura_id'] = Variable<String>(asignaturaId);
    if (!nullToAbsent || carpetaId != null) {
      map['carpeta_id'] = Variable<String>(carpetaId);
    }
    map['titulo'] = Variable<String>(titulo);
    map['orden'] = Variable<int>(orden);
    map['estado'] = Variable<String>(estado);
    if (!nullToAbsent || estudiadoEn != null) {
      map['estudiado_en'] = Variable<DateTime>(estudiadoEn);
    }
    map['repasos_hechos'] = Variable<int>(repasosHechos);
    if (!nullToAbsent || proximoRepaso != null) {
      map['proximo_repaso'] = Variable<DateTime>(proximoRepaso);
    }
    return map;
  }

  TemasCompanion toCompanion(bool nullToAbsent) {
    return TemasCompanion(
      id: Value(id),
      actualizadoEn: Value(actualizadoEn),
      borrado: Value(borrado),
      asignaturaId: Value(asignaturaId),
      carpetaId: carpetaId == null && nullToAbsent
          ? const Value.absent()
          : Value(carpetaId),
      titulo: Value(titulo),
      orden: Value(orden),
      estado: Value(estado),
      estudiadoEn: estudiadoEn == null && nullToAbsent
          ? const Value.absent()
          : Value(estudiadoEn),
      repasosHechos: Value(repasosHechos),
      proximoRepaso: proximoRepaso == null && nullToAbsent
          ? const Value.absent()
          : Value(proximoRepaso),
    );
  }

  factory FilaTema.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return FilaTema(
      id: serializer.fromJson<String>(json['id']),
      actualizadoEn: serializer.fromJson<DateTime>(json['actualizadoEn']),
      borrado: serializer.fromJson<bool>(json['borrado']),
      asignaturaId: serializer.fromJson<String>(json['asignaturaId']),
      carpetaId: serializer.fromJson<String?>(json['carpetaId']),
      titulo: serializer.fromJson<String>(json['titulo']),
      orden: serializer.fromJson<int>(json['orden']),
      estado: serializer.fromJson<String>(json['estado']),
      estudiadoEn: serializer.fromJson<DateTime?>(json['estudiadoEn']),
      repasosHechos: serializer.fromJson<int>(json['repasosHechos']),
      proximoRepaso: serializer.fromJson<DateTime?>(json['proximoRepaso']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'actualizadoEn': serializer.toJson<DateTime>(actualizadoEn),
      'borrado': serializer.toJson<bool>(borrado),
      'asignaturaId': serializer.toJson<String>(asignaturaId),
      'carpetaId': serializer.toJson<String?>(carpetaId),
      'titulo': serializer.toJson<String>(titulo),
      'orden': serializer.toJson<int>(orden),
      'estado': serializer.toJson<String>(estado),
      'estudiadoEn': serializer.toJson<DateTime?>(estudiadoEn),
      'repasosHechos': serializer.toJson<int>(repasosHechos),
      'proximoRepaso': serializer.toJson<DateTime?>(proximoRepaso),
    };
  }

  FilaTema copyWith({
    String? id,
    DateTime? actualizadoEn,
    bool? borrado,
    String? asignaturaId,
    Value<String?> carpetaId = const Value.absent(),
    String? titulo,
    int? orden,
    String? estado,
    Value<DateTime?> estudiadoEn = const Value.absent(),
    int? repasosHechos,
    Value<DateTime?> proximoRepaso = const Value.absent(),
  }) => FilaTema(
    id: id ?? this.id,
    actualizadoEn: actualizadoEn ?? this.actualizadoEn,
    borrado: borrado ?? this.borrado,
    asignaturaId: asignaturaId ?? this.asignaturaId,
    carpetaId: carpetaId.present ? carpetaId.value : this.carpetaId,
    titulo: titulo ?? this.titulo,
    orden: orden ?? this.orden,
    estado: estado ?? this.estado,
    estudiadoEn: estudiadoEn.present ? estudiadoEn.value : this.estudiadoEn,
    repasosHechos: repasosHechos ?? this.repasosHechos,
    proximoRepaso: proximoRepaso.present
        ? proximoRepaso.value
        : this.proximoRepaso,
  );
  FilaTema copyWithCompanion(TemasCompanion data) {
    return FilaTema(
      id: data.id.present ? data.id.value : this.id,
      actualizadoEn: data.actualizadoEn.present
          ? data.actualizadoEn.value
          : this.actualizadoEn,
      borrado: data.borrado.present ? data.borrado.value : this.borrado,
      asignaturaId: data.asignaturaId.present
          ? data.asignaturaId.value
          : this.asignaturaId,
      carpetaId: data.carpetaId.present ? data.carpetaId.value : this.carpetaId,
      titulo: data.titulo.present ? data.titulo.value : this.titulo,
      orden: data.orden.present ? data.orden.value : this.orden,
      estado: data.estado.present ? data.estado.value : this.estado,
      estudiadoEn: data.estudiadoEn.present
          ? data.estudiadoEn.value
          : this.estudiadoEn,
      repasosHechos: data.repasosHechos.present
          ? data.repasosHechos.value
          : this.repasosHechos,
      proximoRepaso: data.proximoRepaso.present
          ? data.proximoRepaso.value
          : this.proximoRepaso,
    );
  }

  @override
  String toString() {
    return (StringBuffer('FilaTema(')
          ..write('id: $id, ')
          ..write('actualizadoEn: $actualizadoEn, ')
          ..write('borrado: $borrado, ')
          ..write('asignaturaId: $asignaturaId, ')
          ..write('carpetaId: $carpetaId, ')
          ..write('titulo: $titulo, ')
          ..write('orden: $orden, ')
          ..write('estado: $estado, ')
          ..write('estudiadoEn: $estudiadoEn, ')
          ..write('repasosHechos: $repasosHechos, ')
          ..write('proximoRepaso: $proximoRepaso')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    actualizadoEn,
    borrado,
    asignaturaId,
    carpetaId,
    titulo,
    orden,
    estado,
    estudiadoEn,
    repasosHechos,
    proximoRepaso,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is FilaTema &&
          other.id == this.id &&
          other.actualizadoEn == this.actualizadoEn &&
          other.borrado == this.borrado &&
          other.asignaturaId == this.asignaturaId &&
          other.carpetaId == this.carpetaId &&
          other.titulo == this.titulo &&
          other.orden == this.orden &&
          other.estado == this.estado &&
          other.estudiadoEn == this.estudiadoEn &&
          other.repasosHechos == this.repasosHechos &&
          other.proximoRepaso == this.proximoRepaso);
}

class TemasCompanion extends UpdateCompanion<FilaTema> {
  final Value<String> id;
  final Value<DateTime> actualizadoEn;
  final Value<bool> borrado;
  final Value<String> asignaturaId;
  final Value<String?> carpetaId;
  final Value<String> titulo;
  final Value<int> orden;
  final Value<String> estado;
  final Value<DateTime?> estudiadoEn;
  final Value<int> repasosHechos;
  final Value<DateTime?> proximoRepaso;
  final Value<int> rowid;
  const TemasCompanion({
    this.id = const Value.absent(),
    this.actualizadoEn = const Value.absent(),
    this.borrado = const Value.absent(),
    this.asignaturaId = const Value.absent(),
    this.carpetaId = const Value.absent(),
    this.titulo = const Value.absent(),
    this.orden = const Value.absent(),
    this.estado = const Value.absent(),
    this.estudiadoEn = const Value.absent(),
    this.repasosHechos = const Value.absent(),
    this.proximoRepaso = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TemasCompanion.insert({
    required String id,
    this.actualizadoEn = const Value.absent(),
    this.borrado = const Value.absent(),
    required String asignaturaId,
    this.carpetaId = const Value.absent(),
    required String titulo,
    this.orden = const Value.absent(),
    this.estado = const Value.absent(),
    this.estudiadoEn = const Value.absent(),
    this.repasosHechos = const Value.absent(),
    this.proximoRepaso = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       asignaturaId = Value(asignaturaId),
       titulo = Value(titulo);
  static Insertable<FilaTema> custom({
    Expression<String>? id,
    Expression<DateTime>? actualizadoEn,
    Expression<bool>? borrado,
    Expression<String>? asignaturaId,
    Expression<String>? carpetaId,
    Expression<String>? titulo,
    Expression<int>? orden,
    Expression<String>? estado,
    Expression<DateTime>? estudiadoEn,
    Expression<int>? repasosHechos,
    Expression<DateTime>? proximoRepaso,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (actualizadoEn != null) 'actualizado_en': actualizadoEn,
      if (borrado != null) 'borrado': borrado,
      if (asignaturaId != null) 'asignatura_id': asignaturaId,
      if (carpetaId != null) 'carpeta_id': carpetaId,
      if (titulo != null) 'titulo': titulo,
      if (orden != null) 'orden': orden,
      if (estado != null) 'estado': estado,
      if (estudiadoEn != null) 'estudiado_en': estudiadoEn,
      if (repasosHechos != null) 'repasos_hechos': repasosHechos,
      if (proximoRepaso != null) 'proximo_repaso': proximoRepaso,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TemasCompanion copyWith({
    Value<String>? id,
    Value<DateTime>? actualizadoEn,
    Value<bool>? borrado,
    Value<String>? asignaturaId,
    Value<String?>? carpetaId,
    Value<String>? titulo,
    Value<int>? orden,
    Value<String>? estado,
    Value<DateTime?>? estudiadoEn,
    Value<int>? repasosHechos,
    Value<DateTime?>? proximoRepaso,
    Value<int>? rowid,
  }) {
    return TemasCompanion(
      id: id ?? this.id,
      actualizadoEn: actualizadoEn ?? this.actualizadoEn,
      borrado: borrado ?? this.borrado,
      asignaturaId: asignaturaId ?? this.asignaturaId,
      carpetaId: carpetaId ?? this.carpetaId,
      titulo: titulo ?? this.titulo,
      orden: orden ?? this.orden,
      estado: estado ?? this.estado,
      estudiadoEn: estudiadoEn ?? this.estudiadoEn,
      repasosHechos: repasosHechos ?? this.repasosHechos,
      proximoRepaso: proximoRepaso ?? this.proximoRepaso,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (actualizadoEn.present) {
      map['actualizado_en'] = Variable<DateTime>(actualizadoEn.value);
    }
    if (borrado.present) {
      map['borrado'] = Variable<bool>(borrado.value);
    }
    if (asignaturaId.present) {
      map['asignatura_id'] = Variable<String>(asignaturaId.value);
    }
    if (carpetaId.present) {
      map['carpeta_id'] = Variable<String>(carpetaId.value);
    }
    if (titulo.present) {
      map['titulo'] = Variable<String>(titulo.value);
    }
    if (orden.present) {
      map['orden'] = Variable<int>(orden.value);
    }
    if (estado.present) {
      map['estado'] = Variable<String>(estado.value);
    }
    if (estudiadoEn.present) {
      map['estudiado_en'] = Variable<DateTime>(estudiadoEn.value);
    }
    if (repasosHechos.present) {
      map['repasos_hechos'] = Variable<int>(repasosHechos.value);
    }
    if (proximoRepaso.present) {
      map['proximo_repaso'] = Variable<DateTime>(proximoRepaso.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TemasCompanion(')
          ..write('id: $id, ')
          ..write('actualizadoEn: $actualizadoEn, ')
          ..write('borrado: $borrado, ')
          ..write('asignaturaId: $asignaturaId, ')
          ..write('carpetaId: $carpetaId, ')
          ..write('titulo: $titulo, ')
          ..write('orden: $orden, ')
          ..write('estado: $estado, ')
          ..write('estudiadoEn: $estudiadoEn, ')
          ..write('repasosHechos: $repasosHechos, ')
          ..write('proximoRepaso: $proximoRepaso, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SuenosTable extends Suenos with TableInfo<$SuenosTable, FilaSueno> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SuenosTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _actualizadoEnMeta = const VerificationMeta(
    'actualizadoEn',
  );
  @override
  late final GeneratedColumn<DateTime> actualizadoEn =
      GeneratedColumn<DateTime>(
        'actualizado_en',
        aliasedName,
        false,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
        defaultValue: currentDateAndTime,
      );
  static const VerificationMeta _borradoMeta = const VerificationMeta(
    'borrado',
  );
  @override
  late final GeneratedColumn<bool> borrado = GeneratedColumn<bool>(
    'borrado',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("borrado" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _fechaMeta = const VerificationMeta('fecha');
  @override
  late final GeneratedColumn<DateTime> fecha = GeneratedColumn<DateTime>(
    'fecha',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _acostarseMeta = const VerificationMeta(
    'acostarse',
  );
  @override
  late final GeneratedColumn<int> acostarse = GeneratedColumn<int>(
    'acostarse',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _levantarseMeta = const VerificationMeta(
    'levantarse',
  );
  @override
  late final GeneratedColumn<int> levantarse = GeneratedColumn<int>(
    'levantarse',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _calidadMeta = const VerificationMeta(
    'calidad',
  );
  @override
  late final GeneratedColumn<int> calidad = GeneratedColumn<int>(
    'calidad',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    actualizadoEn,
    borrado,
    fecha,
    acostarse,
    levantarse,
    calidad,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'suenos';
  @override
  VerificationContext validateIntegrity(
    Insertable<FilaSueno> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('actualizado_en')) {
      context.handle(
        _actualizadoEnMeta,
        actualizadoEn.isAcceptableOrUnknown(
          data['actualizado_en']!,
          _actualizadoEnMeta,
        ),
      );
    }
    if (data.containsKey('borrado')) {
      context.handle(
        _borradoMeta,
        borrado.isAcceptableOrUnknown(data['borrado']!, _borradoMeta),
      );
    }
    if (data.containsKey('fecha')) {
      context.handle(
        _fechaMeta,
        fecha.isAcceptableOrUnknown(data['fecha']!, _fechaMeta),
      );
    } else if (isInserting) {
      context.missing(_fechaMeta);
    }
    if (data.containsKey('acostarse')) {
      context.handle(
        _acostarseMeta,
        acostarse.isAcceptableOrUnknown(data['acostarse']!, _acostarseMeta),
      );
    } else if (isInserting) {
      context.missing(_acostarseMeta);
    }
    if (data.containsKey('levantarse')) {
      context.handle(
        _levantarseMeta,
        levantarse.isAcceptableOrUnknown(data['levantarse']!, _levantarseMeta),
      );
    } else if (isInserting) {
      context.missing(_levantarseMeta);
    }
    if (data.containsKey('calidad')) {
      context.handle(
        _calidadMeta,
        calidad.isAcceptableOrUnknown(data['calidad']!, _calidadMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  FilaSueno map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return FilaSueno(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      actualizadoEn: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}actualizado_en'],
      )!,
      borrado: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}borrado'],
      )!,
      fecha: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}fecha'],
      )!,
      acostarse: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}acostarse'],
      )!,
      levantarse: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}levantarse'],
      )!,
      calidad: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}calidad'],
      ),
    );
  }

  @override
  $SuenosTable createAlias(String alias) {
    return $SuenosTable(attachedDatabase, alias);
  }
}

class FilaSueno extends DataClass implements Insertable<FilaSueno> {
  final String id;
  final DateTime actualizadoEn;
  final bool borrado;
  final DateTime fecha;

  /// Hora de acostarte y de levantarte, en minutos desde medianoche (23:30 → 1410).
  final int acostarse;
  final int levantarse;

  /// Qué tal has dormido (1 = fatal … 5 = genial).
  final int? calidad;
  const FilaSueno({
    required this.id,
    required this.actualizadoEn,
    required this.borrado,
    required this.fecha,
    required this.acostarse,
    required this.levantarse,
    this.calidad,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['actualizado_en'] = Variable<DateTime>(actualizadoEn);
    map['borrado'] = Variable<bool>(borrado);
    map['fecha'] = Variable<DateTime>(fecha);
    map['acostarse'] = Variable<int>(acostarse);
    map['levantarse'] = Variable<int>(levantarse);
    if (!nullToAbsent || calidad != null) {
      map['calidad'] = Variable<int>(calidad);
    }
    return map;
  }

  SuenosCompanion toCompanion(bool nullToAbsent) {
    return SuenosCompanion(
      id: Value(id),
      actualizadoEn: Value(actualizadoEn),
      borrado: Value(borrado),
      fecha: Value(fecha),
      acostarse: Value(acostarse),
      levantarse: Value(levantarse),
      calidad: calidad == null && nullToAbsent
          ? const Value.absent()
          : Value(calidad),
    );
  }

  factory FilaSueno.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return FilaSueno(
      id: serializer.fromJson<String>(json['id']),
      actualizadoEn: serializer.fromJson<DateTime>(json['actualizadoEn']),
      borrado: serializer.fromJson<bool>(json['borrado']),
      fecha: serializer.fromJson<DateTime>(json['fecha']),
      acostarse: serializer.fromJson<int>(json['acostarse']),
      levantarse: serializer.fromJson<int>(json['levantarse']),
      calidad: serializer.fromJson<int?>(json['calidad']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'actualizadoEn': serializer.toJson<DateTime>(actualizadoEn),
      'borrado': serializer.toJson<bool>(borrado),
      'fecha': serializer.toJson<DateTime>(fecha),
      'acostarse': serializer.toJson<int>(acostarse),
      'levantarse': serializer.toJson<int>(levantarse),
      'calidad': serializer.toJson<int?>(calidad),
    };
  }

  FilaSueno copyWith({
    String? id,
    DateTime? actualizadoEn,
    bool? borrado,
    DateTime? fecha,
    int? acostarse,
    int? levantarse,
    Value<int?> calidad = const Value.absent(),
  }) => FilaSueno(
    id: id ?? this.id,
    actualizadoEn: actualizadoEn ?? this.actualizadoEn,
    borrado: borrado ?? this.borrado,
    fecha: fecha ?? this.fecha,
    acostarse: acostarse ?? this.acostarse,
    levantarse: levantarse ?? this.levantarse,
    calidad: calidad.present ? calidad.value : this.calidad,
  );
  FilaSueno copyWithCompanion(SuenosCompanion data) {
    return FilaSueno(
      id: data.id.present ? data.id.value : this.id,
      actualizadoEn: data.actualizadoEn.present
          ? data.actualizadoEn.value
          : this.actualizadoEn,
      borrado: data.borrado.present ? data.borrado.value : this.borrado,
      fecha: data.fecha.present ? data.fecha.value : this.fecha,
      acostarse: data.acostarse.present ? data.acostarse.value : this.acostarse,
      levantarse: data.levantarse.present
          ? data.levantarse.value
          : this.levantarse,
      calidad: data.calidad.present ? data.calidad.value : this.calidad,
    );
  }

  @override
  String toString() {
    return (StringBuffer('FilaSueno(')
          ..write('id: $id, ')
          ..write('actualizadoEn: $actualizadoEn, ')
          ..write('borrado: $borrado, ')
          ..write('fecha: $fecha, ')
          ..write('acostarse: $acostarse, ')
          ..write('levantarse: $levantarse, ')
          ..write('calidad: $calidad')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    actualizadoEn,
    borrado,
    fecha,
    acostarse,
    levantarse,
    calidad,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is FilaSueno &&
          other.id == this.id &&
          other.actualizadoEn == this.actualizadoEn &&
          other.borrado == this.borrado &&
          other.fecha == this.fecha &&
          other.acostarse == this.acostarse &&
          other.levantarse == this.levantarse &&
          other.calidad == this.calidad);
}

class SuenosCompanion extends UpdateCompanion<FilaSueno> {
  final Value<String> id;
  final Value<DateTime> actualizadoEn;
  final Value<bool> borrado;
  final Value<DateTime> fecha;
  final Value<int> acostarse;
  final Value<int> levantarse;
  final Value<int?> calidad;
  final Value<int> rowid;
  const SuenosCompanion({
    this.id = const Value.absent(),
    this.actualizadoEn = const Value.absent(),
    this.borrado = const Value.absent(),
    this.fecha = const Value.absent(),
    this.acostarse = const Value.absent(),
    this.levantarse = const Value.absent(),
    this.calidad = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SuenosCompanion.insert({
    required String id,
    this.actualizadoEn = const Value.absent(),
    this.borrado = const Value.absent(),
    required DateTime fecha,
    required int acostarse,
    required int levantarse,
    this.calidad = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       fecha = Value(fecha),
       acostarse = Value(acostarse),
       levantarse = Value(levantarse);
  static Insertable<FilaSueno> custom({
    Expression<String>? id,
    Expression<DateTime>? actualizadoEn,
    Expression<bool>? borrado,
    Expression<DateTime>? fecha,
    Expression<int>? acostarse,
    Expression<int>? levantarse,
    Expression<int>? calidad,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (actualizadoEn != null) 'actualizado_en': actualizadoEn,
      if (borrado != null) 'borrado': borrado,
      if (fecha != null) 'fecha': fecha,
      if (acostarse != null) 'acostarse': acostarse,
      if (levantarse != null) 'levantarse': levantarse,
      if (calidad != null) 'calidad': calidad,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SuenosCompanion copyWith({
    Value<String>? id,
    Value<DateTime>? actualizadoEn,
    Value<bool>? borrado,
    Value<DateTime>? fecha,
    Value<int>? acostarse,
    Value<int>? levantarse,
    Value<int?>? calidad,
    Value<int>? rowid,
  }) {
    return SuenosCompanion(
      id: id ?? this.id,
      actualizadoEn: actualizadoEn ?? this.actualizadoEn,
      borrado: borrado ?? this.borrado,
      fecha: fecha ?? this.fecha,
      acostarse: acostarse ?? this.acostarse,
      levantarse: levantarse ?? this.levantarse,
      calidad: calidad ?? this.calidad,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (actualizadoEn.present) {
      map['actualizado_en'] = Variable<DateTime>(actualizadoEn.value);
    }
    if (borrado.present) {
      map['borrado'] = Variable<bool>(borrado.value);
    }
    if (fecha.present) {
      map['fecha'] = Variable<DateTime>(fecha.value);
    }
    if (acostarse.present) {
      map['acostarse'] = Variable<int>(acostarse.value);
    }
    if (levantarse.present) {
      map['levantarse'] = Variable<int>(levantarse.value);
    }
    if (calidad.present) {
      map['calidad'] = Variable<int>(calidad.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SuenosCompanion(')
          ..write('id: $id, ')
          ..write('actualizadoEn: $actualizadoEn, ')
          ..write('borrado: $borrado, ')
          ..write('fecha: $fecha, ')
          ..write('acostarse: $acostarse, ')
          ..write('levantarse: $levantarse, ')
          ..write('calidad: $calidad, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ActividadesTable extends Actividades
    with TableInfo<$ActividadesTable, FilaActividad> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ActividadesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _actualizadoEnMeta = const VerificationMeta(
    'actualizadoEn',
  );
  @override
  late final GeneratedColumn<DateTime> actualizadoEn =
      GeneratedColumn<DateTime>(
        'actualizado_en',
        aliasedName,
        false,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
        defaultValue: currentDateAndTime,
      );
  static const VerificationMeta _borradoMeta = const VerificationMeta(
    'borrado',
  );
  @override
  late final GeneratedColumn<bool> borrado = GeneratedColumn<bool>(
    'borrado',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("borrado" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _nombreMeta = const VerificationMeta('nombre');
  @override
  late final GeneratedColumn<String> nombre = GeneratedColumn<String>(
    'nombre',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _diasMeta = const VerificationMeta('dias');
  @override
  late final GeneratedColumn<String> dias = GeneratedColumn<String>(
    'dias',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _inicioMeta = const VerificationMeta('inicio');
  @override
  late final GeneratedColumn<int> inicio = GeneratedColumn<int>(
    'inicio',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _finMeta = const VerificationMeta('fin');
  @override
  late final GeneratedColumn<int> fin = GeneratedColumn<int>(
    'fin',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _lugarMeta = const VerificationMeta('lugar');
  @override
  late final GeneratedColumn<String> lugar = GeneratedColumn<String>(
    'lugar',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _colorIdMeta = const VerificationMeta(
    'colorId',
  );
  @override
  late final GeneratedColumn<String> colorId = GeneratedColumn<String>(
    'color_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _avisoMeta = const VerificationMeta('aviso');
  @override
  late final GeneratedColumn<bool> aviso = GeneratedColumn<bool>(
    'aviso',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("aviso" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    actualizadoEn,
    borrado,
    nombre,
    dias,
    inicio,
    fin,
    lugar,
    colorId,
    aviso,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'actividades';
  @override
  VerificationContext validateIntegrity(
    Insertable<FilaActividad> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('actualizado_en')) {
      context.handle(
        _actualizadoEnMeta,
        actualizadoEn.isAcceptableOrUnknown(
          data['actualizado_en']!,
          _actualizadoEnMeta,
        ),
      );
    }
    if (data.containsKey('borrado')) {
      context.handle(
        _borradoMeta,
        borrado.isAcceptableOrUnknown(data['borrado']!, _borradoMeta),
      );
    }
    if (data.containsKey('nombre')) {
      context.handle(
        _nombreMeta,
        nombre.isAcceptableOrUnknown(data['nombre']!, _nombreMeta),
      );
    } else if (isInserting) {
      context.missing(_nombreMeta);
    }
    if (data.containsKey('dias')) {
      context.handle(
        _diasMeta,
        dias.isAcceptableOrUnknown(data['dias']!, _diasMeta),
      );
    } else if (isInserting) {
      context.missing(_diasMeta);
    }
    if (data.containsKey('inicio')) {
      context.handle(
        _inicioMeta,
        inicio.isAcceptableOrUnknown(data['inicio']!, _inicioMeta),
      );
    } else if (isInserting) {
      context.missing(_inicioMeta);
    }
    if (data.containsKey('fin')) {
      context.handle(
        _finMeta,
        fin.isAcceptableOrUnknown(data['fin']!, _finMeta),
      );
    } else if (isInserting) {
      context.missing(_finMeta);
    }
    if (data.containsKey('lugar')) {
      context.handle(
        _lugarMeta,
        lugar.isAcceptableOrUnknown(data['lugar']!, _lugarMeta),
      );
    }
    if (data.containsKey('color_id')) {
      context.handle(
        _colorIdMeta,
        colorId.isAcceptableOrUnknown(data['color_id']!, _colorIdMeta),
      );
    } else if (isInserting) {
      context.missing(_colorIdMeta);
    }
    if (data.containsKey('aviso')) {
      context.handle(
        _avisoMeta,
        aviso.isAcceptableOrUnknown(data['aviso']!, _avisoMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  FilaActividad map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return FilaActividad(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      actualizadoEn: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}actualizado_en'],
      )!,
      borrado: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}borrado'],
      )!,
      nombre: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}nombre'],
      )!,
      dias: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}dias'],
      )!,
      inicio: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}inicio'],
      )!,
      fin: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}fin'],
      )!,
      lugar: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}lugar'],
      ),
      colorId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}color_id'],
      )!,
      aviso: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}aviso'],
      )!,
    );
  }

  @override
  $ActividadesTable createAlias(String alias) {
    return $ActividadesTable(attachedDatabase, alias);
  }
}

class FilaActividad extends DataClass implements Insertable<FilaActividad> {
  final String id;
  final DateTime actualizadoEn;
  final bool borrado;
  final String nombre;

  /// Días de la semana: "1,3" = lunes y miércoles.
  final String dias;
  final int inicio;
  final int fin;
  final String? lugar;
  final String colorId;

  /// Avisar un rato antes.
  final bool aviso;
  const FilaActividad({
    required this.id,
    required this.actualizadoEn,
    required this.borrado,
    required this.nombre,
    required this.dias,
    required this.inicio,
    required this.fin,
    this.lugar,
    required this.colorId,
    required this.aviso,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['actualizado_en'] = Variable<DateTime>(actualizadoEn);
    map['borrado'] = Variable<bool>(borrado);
    map['nombre'] = Variable<String>(nombre);
    map['dias'] = Variable<String>(dias);
    map['inicio'] = Variable<int>(inicio);
    map['fin'] = Variable<int>(fin);
    if (!nullToAbsent || lugar != null) {
      map['lugar'] = Variable<String>(lugar);
    }
    map['color_id'] = Variable<String>(colorId);
    map['aviso'] = Variable<bool>(aviso);
    return map;
  }

  ActividadesCompanion toCompanion(bool nullToAbsent) {
    return ActividadesCompanion(
      id: Value(id),
      actualizadoEn: Value(actualizadoEn),
      borrado: Value(borrado),
      nombre: Value(nombre),
      dias: Value(dias),
      inicio: Value(inicio),
      fin: Value(fin),
      lugar: lugar == null && nullToAbsent
          ? const Value.absent()
          : Value(lugar),
      colorId: Value(colorId),
      aviso: Value(aviso),
    );
  }

  factory FilaActividad.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return FilaActividad(
      id: serializer.fromJson<String>(json['id']),
      actualizadoEn: serializer.fromJson<DateTime>(json['actualizadoEn']),
      borrado: serializer.fromJson<bool>(json['borrado']),
      nombre: serializer.fromJson<String>(json['nombre']),
      dias: serializer.fromJson<String>(json['dias']),
      inicio: serializer.fromJson<int>(json['inicio']),
      fin: serializer.fromJson<int>(json['fin']),
      lugar: serializer.fromJson<String?>(json['lugar']),
      colorId: serializer.fromJson<String>(json['colorId']),
      aviso: serializer.fromJson<bool>(json['aviso']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'actualizadoEn': serializer.toJson<DateTime>(actualizadoEn),
      'borrado': serializer.toJson<bool>(borrado),
      'nombre': serializer.toJson<String>(nombre),
      'dias': serializer.toJson<String>(dias),
      'inicio': serializer.toJson<int>(inicio),
      'fin': serializer.toJson<int>(fin),
      'lugar': serializer.toJson<String?>(lugar),
      'colorId': serializer.toJson<String>(colorId),
      'aviso': serializer.toJson<bool>(aviso),
    };
  }

  FilaActividad copyWith({
    String? id,
    DateTime? actualizadoEn,
    bool? borrado,
    String? nombre,
    String? dias,
    int? inicio,
    int? fin,
    Value<String?> lugar = const Value.absent(),
    String? colorId,
    bool? aviso,
  }) => FilaActividad(
    id: id ?? this.id,
    actualizadoEn: actualizadoEn ?? this.actualizadoEn,
    borrado: borrado ?? this.borrado,
    nombre: nombre ?? this.nombre,
    dias: dias ?? this.dias,
    inicio: inicio ?? this.inicio,
    fin: fin ?? this.fin,
    lugar: lugar.present ? lugar.value : this.lugar,
    colorId: colorId ?? this.colorId,
    aviso: aviso ?? this.aviso,
  );
  FilaActividad copyWithCompanion(ActividadesCompanion data) {
    return FilaActividad(
      id: data.id.present ? data.id.value : this.id,
      actualizadoEn: data.actualizadoEn.present
          ? data.actualizadoEn.value
          : this.actualizadoEn,
      borrado: data.borrado.present ? data.borrado.value : this.borrado,
      nombre: data.nombre.present ? data.nombre.value : this.nombre,
      dias: data.dias.present ? data.dias.value : this.dias,
      inicio: data.inicio.present ? data.inicio.value : this.inicio,
      fin: data.fin.present ? data.fin.value : this.fin,
      lugar: data.lugar.present ? data.lugar.value : this.lugar,
      colorId: data.colorId.present ? data.colorId.value : this.colorId,
      aviso: data.aviso.present ? data.aviso.value : this.aviso,
    );
  }

  @override
  String toString() {
    return (StringBuffer('FilaActividad(')
          ..write('id: $id, ')
          ..write('actualizadoEn: $actualizadoEn, ')
          ..write('borrado: $borrado, ')
          ..write('nombre: $nombre, ')
          ..write('dias: $dias, ')
          ..write('inicio: $inicio, ')
          ..write('fin: $fin, ')
          ..write('lugar: $lugar, ')
          ..write('colorId: $colorId, ')
          ..write('aviso: $aviso')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    actualizadoEn,
    borrado,
    nombre,
    dias,
    inicio,
    fin,
    lugar,
    colorId,
    aviso,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is FilaActividad &&
          other.id == this.id &&
          other.actualizadoEn == this.actualizadoEn &&
          other.borrado == this.borrado &&
          other.nombre == this.nombre &&
          other.dias == this.dias &&
          other.inicio == this.inicio &&
          other.fin == this.fin &&
          other.lugar == this.lugar &&
          other.colorId == this.colorId &&
          other.aviso == this.aviso);
}

class ActividadesCompanion extends UpdateCompanion<FilaActividad> {
  final Value<String> id;
  final Value<DateTime> actualizadoEn;
  final Value<bool> borrado;
  final Value<String> nombre;
  final Value<String> dias;
  final Value<int> inicio;
  final Value<int> fin;
  final Value<String?> lugar;
  final Value<String> colorId;
  final Value<bool> aviso;
  final Value<int> rowid;
  const ActividadesCompanion({
    this.id = const Value.absent(),
    this.actualizadoEn = const Value.absent(),
    this.borrado = const Value.absent(),
    this.nombre = const Value.absent(),
    this.dias = const Value.absent(),
    this.inicio = const Value.absent(),
    this.fin = const Value.absent(),
    this.lugar = const Value.absent(),
    this.colorId = const Value.absent(),
    this.aviso = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ActividadesCompanion.insert({
    required String id,
    this.actualizadoEn = const Value.absent(),
    this.borrado = const Value.absent(),
    required String nombre,
    required String dias,
    required int inicio,
    required int fin,
    this.lugar = const Value.absent(),
    required String colorId,
    this.aviso = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       nombre = Value(nombre),
       dias = Value(dias),
       inicio = Value(inicio),
       fin = Value(fin),
       colorId = Value(colorId);
  static Insertable<FilaActividad> custom({
    Expression<String>? id,
    Expression<DateTime>? actualizadoEn,
    Expression<bool>? borrado,
    Expression<String>? nombre,
    Expression<String>? dias,
    Expression<int>? inicio,
    Expression<int>? fin,
    Expression<String>? lugar,
    Expression<String>? colorId,
    Expression<bool>? aviso,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (actualizadoEn != null) 'actualizado_en': actualizadoEn,
      if (borrado != null) 'borrado': borrado,
      if (nombre != null) 'nombre': nombre,
      if (dias != null) 'dias': dias,
      if (inicio != null) 'inicio': inicio,
      if (fin != null) 'fin': fin,
      if (lugar != null) 'lugar': lugar,
      if (colorId != null) 'color_id': colorId,
      if (aviso != null) 'aviso': aviso,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ActividadesCompanion copyWith({
    Value<String>? id,
    Value<DateTime>? actualizadoEn,
    Value<bool>? borrado,
    Value<String>? nombre,
    Value<String>? dias,
    Value<int>? inicio,
    Value<int>? fin,
    Value<String?>? lugar,
    Value<String>? colorId,
    Value<bool>? aviso,
    Value<int>? rowid,
  }) {
    return ActividadesCompanion(
      id: id ?? this.id,
      actualizadoEn: actualizadoEn ?? this.actualizadoEn,
      borrado: borrado ?? this.borrado,
      nombre: nombre ?? this.nombre,
      dias: dias ?? this.dias,
      inicio: inicio ?? this.inicio,
      fin: fin ?? this.fin,
      lugar: lugar ?? this.lugar,
      colorId: colorId ?? this.colorId,
      aviso: aviso ?? this.aviso,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (actualizadoEn.present) {
      map['actualizado_en'] = Variable<DateTime>(actualizadoEn.value);
    }
    if (borrado.present) {
      map['borrado'] = Variable<bool>(borrado.value);
    }
    if (nombre.present) {
      map['nombre'] = Variable<String>(nombre.value);
    }
    if (dias.present) {
      map['dias'] = Variable<String>(dias.value);
    }
    if (inicio.present) {
      map['inicio'] = Variable<int>(inicio.value);
    }
    if (fin.present) {
      map['fin'] = Variable<int>(fin.value);
    }
    if (lugar.present) {
      map['lugar'] = Variable<String>(lugar.value);
    }
    if (colorId.present) {
      map['color_id'] = Variable<String>(colorId.value);
    }
    if (aviso.present) {
      map['aviso'] = Variable<bool>(aviso.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ActividadesCompanion(')
          ..write('id: $id, ')
          ..write('actualizadoEn: $actualizadoEn, ')
          ..write('borrado: $borrado, ')
          ..write('nombre: $nombre, ')
          ..write('dias: $dias, ')
          ..write('inicio: $inicio, ')
          ..write('fin: $fin, ')
          ..write('lugar: $lugar, ')
          ..write('colorId: $colorId, ')
          ..write('aviso: $aviso, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CarpetasTable extends Carpetas
    with TableInfo<$CarpetasTable, FilaCarpeta> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CarpetasTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _actualizadoEnMeta = const VerificationMeta(
    'actualizadoEn',
  );
  @override
  late final GeneratedColumn<DateTime> actualizadoEn =
      GeneratedColumn<DateTime>(
        'actualizado_en',
        aliasedName,
        false,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
        defaultValue: currentDateAndTime,
      );
  static const VerificationMeta _borradoMeta = const VerificationMeta(
    'borrado',
  );
  @override
  late final GeneratedColumn<bool> borrado = GeneratedColumn<bool>(
    'borrado',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("borrado" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _asignaturaIdMeta = const VerificationMeta(
    'asignaturaId',
  );
  @override
  late final GeneratedColumn<String> asignaturaId = GeneratedColumn<String>(
    'asignatura_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _padreIdMeta = const VerificationMeta(
    'padreId',
  );
  @override
  late final GeneratedColumn<String> padreId = GeneratedColumn<String>(
    'padre_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _nombreMeta = const VerificationMeta('nombre');
  @override
  late final GeneratedColumn<String> nombre = GeneratedColumn<String>(
    'nombre',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _ordenMeta = const VerificationMeta('orden');
  @override
  late final GeneratedColumn<int> orden = GeneratedColumn<int>(
    'orden',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    actualizadoEn,
    borrado,
    asignaturaId,
    padreId,
    nombre,
    orden,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'carpetas';
  @override
  VerificationContext validateIntegrity(
    Insertable<FilaCarpeta> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('actualizado_en')) {
      context.handle(
        _actualizadoEnMeta,
        actualizadoEn.isAcceptableOrUnknown(
          data['actualizado_en']!,
          _actualizadoEnMeta,
        ),
      );
    }
    if (data.containsKey('borrado')) {
      context.handle(
        _borradoMeta,
        borrado.isAcceptableOrUnknown(data['borrado']!, _borradoMeta),
      );
    }
    if (data.containsKey('asignatura_id')) {
      context.handle(
        _asignaturaIdMeta,
        asignaturaId.isAcceptableOrUnknown(
          data['asignatura_id']!,
          _asignaturaIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_asignaturaIdMeta);
    }
    if (data.containsKey('padre_id')) {
      context.handle(
        _padreIdMeta,
        padreId.isAcceptableOrUnknown(data['padre_id']!, _padreIdMeta),
      );
    }
    if (data.containsKey('nombre')) {
      context.handle(
        _nombreMeta,
        nombre.isAcceptableOrUnknown(data['nombre']!, _nombreMeta),
      );
    } else if (isInserting) {
      context.missing(_nombreMeta);
    }
    if (data.containsKey('orden')) {
      context.handle(
        _ordenMeta,
        orden.isAcceptableOrUnknown(data['orden']!, _ordenMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  FilaCarpeta map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return FilaCarpeta(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      actualizadoEn: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}actualizado_en'],
      )!,
      borrado: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}borrado'],
      )!,
      asignaturaId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}asignatura_id'],
      )!,
      padreId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}padre_id'],
      ),
      nombre: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}nombre'],
      )!,
      orden: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}orden'],
      )!,
    );
  }

  @override
  $CarpetasTable createAlias(String alias) {
    return $CarpetasTable(attachedDatabase, alias);
  }
}

class FilaCarpeta extends DataClass implements Insertable<FilaCarpeta> {
  final String id;
  final DateTime actualizadoEn;
  final bool borrado;
  final String asignaturaId;

  /// Carpeta de la que cuelga (null = directamente en la asignatura).
  final String? padreId;
  final String nombre;
  final int orden;
  const FilaCarpeta({
    required this.id,
    required this.actualizadoEn,
    required this.borrado,
    required this.asignaturaId,
    this.padreId,
    required this.nombre,
    required this.orden,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['actualizado_en'] = Variable<DateTime>(actualizadoEn);
    map['borrado'] = Variable<bool>(borrado);
    map['asignatura_id'] = Variable<String>(asignaturaId);
    if (!nullToAbsent || padreId != null) {
      map['padre_id'] = Variable<String>(padreId);
    }
    map['nombre'] = Variable<String>(nombre);
    map['orden'] = Variable<int>(orden);
    return map;
  }

  CarpetasCompanion toCompanion(bool nullToAbsent) {
    return CarpetasCompanion(
      id: Value(id),
      actualizadoEn: Value(actualizadoEn),
      borrado: Value(borrado),
      asignaturaId: Value(asignaturaId),
      padreId: padreId == null && nullToAbsent
          ? const Value.absent()
          : Value(padreId),
      nombre: Value(nombre),
      orden: Value(orden),
    );
  }

  factory FilaCarpeta.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return FilaCarpeta(
      id: serializer.fromJson<String>(json['id']),
      actualizadoEn: serializer.fromJson<DateTime>(json['actualizadoEn']),
      borrado: serializer.fromJson<bool>(json['borrado']),
      asignaturaId: serializer.fromJson<String>(json['asignaturaId']),
      padreId: serializer.fromJson<String?>(json['padreId']),
      nombre: serializer.fromJson<String>(json['nombre']),
      orden: serializer.fromJson<int>(json['orden']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'actualizadoEn': serializer.toJson<DateTime>(actualizadoEn),
      'borrado': serializer.toJson<bool>(borrado),
      'asignaturaId': serializer.toJson<String>(asignaturaId),
      'padreId': serializer.toJson<String?>(padreId),
      'nombre': serializer.toJson<String>(nombre),
      'orden': serializer.toJson<int>(orden),
    };
  }

  FilaCarpeta copyWith({
    String? id,
    DateTime? actualizadoEn,
    bool? borrado,
    String? asignaturaId,
    Value<String?> padreId = const Value.absent(),
    String? nombre,
    int? orden,
  }) => FilaCarpeta(
    id: id ?? this.id,
    actualizadoEn: actualizadoEn ?? this.actualizadoEn,
    borrado: borrado ?? this.borrado,
    asignaturaId: asignaturaId ?? this.asignaturaId,
    padreId: padreId.present ? padreId.value : this.padreId,
    nombre: nombre ?? this.nombre,
    orden: orden ?? this.orden,
  );
  FilaCarpeta copyWithCompanion(CarpetasCompanion data) {
    return FilaCarpeta(
      id: data.id.present ? data.id.value : this.id,
      actualizadoEn: data.actualizadoEn.present
          ? data.actualizadoEn.value
          : this.actualizadoEn,
      borrado: data.borrado.present ? data.borrado.value : this.borrado,
      asignaturaId: data.asignaturaId.present
          ? data.asignaturaId.value
          : this.asignaturaId,
      padreId: data.padreId.present ? data.padreId.value : this.padreId,
      nombre: data.nombre.present ? data.nombre.value : this.nombre,
      orden: data.orden.present ? data.orden.value : this.orden,
    );
  }

  @override
  String toString() {
    return (StringBuffer('FilaCarpeta(')
          ..write('id: $id, ')
          ..write('actualizadoEn: $actualizadoEn, ')
          ..write('borrado: $borrado, ')
          ..write('asignaturaId: $asignaturaId, ')
          ..write('padreId: $padreId, ')
          ..write('nombre: $nombre, ')
          ..write('orden: $orden')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    actualizadoEn,
    borrado,
    asignaturaId,
    padreId,
    nombre,
    orden,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is FilaCarpeta &&
          other.id == this.id &&
          other.actualizadoEn == this.actualizadoEn &&
          other.borrado == this.borrado &&
          other.asignaturaId == this.asignaturaId &&
          other.padreId == this.padreId &&
          other.nombre == this.nombre &&
          other.orden == this.orden);
}

class CarpetasCompanion extends UpdateCompanion<FilaCarpeta> {
  final Value<String> id;
  final Value<DateTime> actualizadoEn;
  final Value<bool> borrado;
  final Value<String> asignaturaId;
  final Value<String?> padreId;
  final Value<String> nombre;
  final Value<int> orden;
  final Value<int> rowid;
  const CarpetasCompanion({
    this.id = const Value.absent(),
    this.actualizadoEn = const Value.absent(),
    this.borrado = const Value.absent(),
    this.asignaturaId = const Value.absent(),
    this.padreId = const Value.absent(),
    this.nombre = const Value.absent(),
    this.orden = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CarpetasCompanion.insert({
    required String id,
    this.actualizadoEn = const Value.absent(),
    this.borrado = const Value.absent(),
    required String asignaturaId,
    this.padreId = const Value.absent(),
    required String nombre,
    this.orden = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       asignaturaId = Value(asignaturaId),
       nombre = Value(nombre);
  static Insertable<FilaCarpeta> custom({
    Expression<String>? id,
    Expression<DateTime>? actualizadoEn,
    Expression<bool>? borrado,
    Expression<String>? asignaturaId,
    Expression<String>? padreId,
    Expression<String>? nombre,
    Expression<int>? orden,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (actualizadoEn != null) 'actualizado_en': actualizadoEn,
      if (borrado != null) 'borrado': borrado,
      if (asignaturaId != null) 'asignatura_id': asignaturaId,
      if (padreId != null) 'padre_id': padreId,
      if (nombre != null) 'nombre': nombre,
      if (orden != null) 'orden': orden,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CarpetasCompanion copyWith({
    Value<String>? id,
    Value<DateTime>? actualizadoEn,
    Value<bool>? borrado,
    Value<String>? asignaturaId,
    Value<String?>? padreId,
    Value<String>? nombre,
    Value<int>? orden,
    Value<int>? rowid,
  }) {
    return CarpetasCompanion(
      id: id ?? this.id,
      actualizadoEn: actualizadoEn ?? this.actualizadoEn,
      borrado: borrado ?? this.borrado,
      asignaturaId: asignaturaId ?? this.asignaturaId,
      padreId: padreId ?? this.padreId,
      nombre: nombre ?? this.nombre,
      orden: orden ?? this.orden,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (actualizadoEn.present) {
      map['actualizado_en'] = Variable<DateTime>(actualizadoEn.value);
    }
    if (borrado.present) {
      map['borrado'] = Variable<bool>(borrado.value);
    }
    if (asignaturaId.present) {
      map['asignatura_id'] = Variable<String>(asignaturaId.value);
    }
    if (padreId.present) {
      map['padre_id'] = Variable<String>(padreId.value);
    }
    if (nombre.present) {
      map['nombre'] = Variable<String>(nombre.value);
    }
    if (orden.present) {
      map['orden'] = Variable<int>(orden.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CarpetasCompanion(')
          ..write('id: $id, ')
          ..write('actualizadoEn: $actualizadoEn, ')
          ..write('borrado: $borrado, ')
          ..write('asignaturaId: $asignaturaId, ')
          ..write('padreId: $padreId, ')
          ..write('nombre: $nombre, ')
          ..write('orden: $orden, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ArchivosTable extends Archivos
    with TableInfo<$ArchivosTable, FilaArchivo> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ArchivosTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _actualizadoEnMeta = const VerificationMeta(
    'actualizadoEn',
  );
  @override
  late final GeneratedColumn<DateTime> actualizadoEn =
      GeneratedColumn<DateTime>(
        'actualizado_en',
        aliasedName,
        false,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
        defaultValue: currentDateAndTime,
      );
  static const VerificationMeta _borradoMeta = const VerificationMeta(
    'borrado',
  );
  @override
  late final GeneratedColumn<bool> borrado = GeneratedColumn<bool>(
    'borrado',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("borrado" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _nombreMeta = const VerificationMeta('nombre');
  @override
  late final GeneratedColumn<String> nombre = GeneratedColumn<String>(
    'nombre',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _extensionMeta = const VerificationMeta(
    'extension',
  );
  @override
  late final GeneratedColumn<String> extension = GeneratedColumn<String>(
    'extension',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _tamanoMeta = const VerificationMeta('tamano');
  @override
  late final GeneratedColumn<int> tamano = GeneratedColumn<int>(
    'tamano',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _asignaturaIdMeta = const VerificationMeta(
    'asignaturaId',
  );
  @override
  late final GeneratedColumn<String> asignaturaId = GeneratedColumn<String>(
    'asignatura_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _carpetaIdMeta = const VerificationMeta(
    'carpetaId',
  );
  @override
  late final GeneratedColumn<String> carpetaId = GeneratedColumn<String>(
    'carpeta_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _temaIdMeta = const VerificationMeta('temaId');
  @override
  late final GeneratedColumn<String> temaId = GeneratedColumn<String>(
    'tema_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _huellaMeta = const VerificationMeta('huella');
  @override
  late final GeneratedColumn<String> huella = GeneratedColumn<String>(
    'huella',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _paginasMeta = const VerificationMeta(
    'paginas',
  );
  @override
  late final GeneratedColumn<int> paginas = GeneratedColumn<int>(
    'paginas',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _ultimaPaginaMeta = const VerificationMeta(
    'ultimaPagina',
  );
  @override
  late final GeneratedColumn<int> ultimaPagina = GeneratedColumn<int>(
    'ultima_pagina',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _abiertoEnMeta = const VerificationMeta(
    'abiertoEn',
  );
  @override
  late final GeneratedColumn<DateTime> abiertoEn = GeneratedColumn<DateTime>(
    'abierto_en',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _anadidoEnMeta = const VerificationMeta(
    'anadidoEn',
  );
  @override
  late final GeneratedColumn<DateTime> anadidoEn = GeneratedColumn<DateTime>(
    'anadido_en',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    actualizadoEn,
    borrado,
    nombre,
    extension,
    tamano,
    asignaturaId,
    carpetaId,
    temaId,
    huella,
    paginas,
    ultimaPagina,
    abiertoEn,
    anadidoEn,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'archivos';
  @override
  VerificationContext validateIntegrity(
    Insertable<FilaArchivo> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('actualizado_en')) {
      context.handle(
        _actualizadoEnMeta,
        actualizadoEn.isAcceptableOrUnknown(
          data['actualizado_en']!,
          _actualizadoEnMeta,
        ),
      );
    }
    if (data.containsKey('borrado')) {
      context.handle(
        _borradoMeta,
        borrado.isAcceptableOrUnknown(data['borrado']!, _borradoMeta),
      );
    }
    if (data.containsKey('nombre')) {
      context.handle(
        _nombreMeta,
        nombre.isAcceptableOrUnknown(data['nombre']!, _nombreMeta),
      );
    } else if (isInserting) {
      context.missing(_nombreMeta);
    }
    if (data.containsKey('extension')) {
      context.handle(
        _extensionMeta,
        extension.isAcceptableOrUnknown(data['extension']!, _extensionMeta),
      );
    } else if (isInserting) {
      context.missing(_extensionMeta);
    }
    if (data.containsKey('tamano')) {
      context.handle(
        _tamanoMeta,
        tamano.isAcceptableOrUnknown(data['tamano']!, _tamanoMeta),
      );
    }
    if (data.containsKey('asignatura_id')) {
      context.handle(
        _asignaturaIdMeta,
        asignaturaId.isAcceptableOrUnknown(
          data['asignatura_id']!,
          _asignaturaIdMeta,
        ),
      );
    }
    if (data.containsKey('carpeta_id')) {
      context.handle(
        _carpetaIdMeta,
        carpetaId.isAcceptableOrUnknown(data['carpeta_id']!, _carpetaIdMeta),
      );
    }
    if (data.containsKey('tema_id')) {
      context.handle(
        _temaIdMeta,
        temaId.isAcceptableOrUnknown(data['tema_id']!, _temaIdMeta),
      );
    }
    if (data.containsKey('huella')) {
      context.handle(
        _huellaMeta,
        huella.isAcceptableOrUnknown(data['huella']!, _huellaMeta),
      );
    }
    if (data.containsKey('paginas')) {
      context.handle(
        _paginasMeta,
        paginas.isAcceptableOrUnknown(data['paginas']!, _paginasMeta),
      );
    }
    if (data.containsKey('ultima_pagina')) {
      context.handle(
        _ultimaPaginaMeta,
        ultimaPagina.isAcceptableOrUnknown(
          data['ultima_pagina']!,
          _ultimaPaginaMeta,
        ),
      );
    }
    if (data.containsKey('abierto_en')) {
      context.handle(
        _abiertoEnMeta,
        abiertoEn.isAcceptableOrUnknown(data['abierto_en']!, _abiertoEnMeta),
      );
    }
    if (data.containsKey('anadido_en')) {
      context.handle(
        _anadidoEnMeta,
        anadidoEn.isAcceptableOrUnknown(data['anadido_en']!, _anadidoEnMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  FilaArchivo map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return FilaArchivo(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      actualizadoEn: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}actualizado_en'],
      )!,
      borrado: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}borrado'],
      )!,
      nombre: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}nombre'],
      )!,
      extension: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}extension'],
      )!,
      tamano: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}tamano'],
      )!,
      asignaturaId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}asignatura_id'],
      ),
      carpetaId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}carpeta_id'],
      ),
      temaId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tema_id'],
      ),
      huella: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}huella'],
      ),
      paginas: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}paginas'],
      ),
      ultimaPagina: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}ultima_pagina'],
      )!,
      abiertoEn: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}abierto_en'],
      ),
      anadidoEn: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}anadido_en'],
      )!,
    );
  }

  @override
  $ArchivosTable createAlias(String alias) {
    return $ArchivosTable(attachedDatabase, alias);
  }
}

class FilaArchivo extends DataClass implements Insertable<FilaArchivo> {
  final String id;
  final DateTime actualizadoEn;
  final bool borrado;
  final String nombre;
  final String extension;
  final int tamano;

  /// Dónde está. Sin asignatura = "Por ordenar".
  final String? asignaturaId;
  final String? carpetaId;
  final String? temaId;

  /// Huella del contenido (para no guardarlo dos veces y para pasarlo a otro aparato).
  final String? huella;
  final int? paginas;

  /// Página por la que ibas (PDF), empezando en 1.
  final int ultimaPagina;
  final DateTime? abiertoEn;
  final DateTime anadidoEn;
  const FilaArchivo({
    required this.id,
    required this.actualizadoEn,
    required this.borrado,
    required this.nombre,
    required this.extension,
    required this.tamano,
    this.asignaturaId,
    this.carpetaId,
    this.temaId,
    this.huella,
    this.paginas,
    required this.ultimaPagina,
    this.abiertoEn,
    required this.anadidoEn,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['actualizado_en'] = Variable<DateTime>(actualizadoEn);
    map['borrado'] = Variable<bool>(borrado);
    map['nombre'] = Variable<String>(nombre);
    map['extension'] = Variable<String>(extension);
    map['tamano'] = Variable<int>(tamano);
    if (!nullToAbsent || asignaturaId != null) {
      map['asignatura_id'] = Variable<String>(asignaturaId);
    }
    if (!nullToAbsent || carpetaId != null) {
      map['carpeta_id'] = Variable<String>(carpetaId);
    }
    if (!nullToAbsent || temaId != null) {
      map['tema_id'] = Variable<String>(temaId);
    }
    if (!nullToAbsent || huella != null) {
      map['huella'] = Variable<String>(huella);
    }
    if (!nullToAbsent || paginas != null) {
      map['paginas'] = Variable<int>(paginas);
    }
    map['ultima_pagina'] = Variable<int>(ultimaPagina);
    if (!nullToAbsent || abiertoEn != null) {
      map['abierto_en'] = Variable<DateTime>(abiertoEn);
    }
    map['anadido_en'] = Variable<DateTime>(anadidoEn);
    return map;
  }

  ArchivosCompanion toCompanion(bool nullToAbsent) {
    return ArchivosCompanion(
      id: Value(id),
      actualizadoEn: Value(actualizadoEn),
      borrado: Value(borrado),
      nombre: Value(nombre),
      extension: Value(extension),
      tamano: Value(tamano),
      asignaturaId: asignaturaId == null && nullToAbsent
          ? const Value.absent()
          : Value(asignaturaId),
      carpetaId: carpetaId == null && nullToAbsent
          ? const Value.absent()
          : Value(carpetaId),
      temaId: temaId == null && nullToAbsent
          ? const Value.absent()
          : Value(temaId),
      huella: huella == null && nullToAbsent
          ? const Value.absent()
          : Value(huella),
      paginas: paginas == null && nullToAbsent
          ? const Value.absent()
          : Value(paginas),
      ultimaPagina: Value(ultimaPagina),
      abiertoEn: abiertoEn == null && nullToAbsent
          ? const Value.absent()
          : Value(abiertoEn),
      anadidoEn: Value(anadidoEn),
    );
  }

  factory FilaArchivo.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return FilaArchivo(
      id: serializer.fromJson<String>(json['id']),
      actualizadoEn: serializer.fromJson<DateTime>(json['actualizadoEn']),
      borrado: serializer.fromJson<bool>(json['borrado']),
      nombre: serializer.fromJson<String>(json['nombre']),
      extension: serializer.fromJson<String>(json['extension']),
      tamano: serializer.fromJson<int>(json['tamano']),
      asignaturaId: serializer.fromJson<String?>(json['asignaturaId']),
      carpetaId: serializer.fromJson<String?>(json['carpetaId']),
      temaId: serializer.fromJson<String?>(json['temaId']),
      huella: serializer.fromJson<String?>(json['huella']),
      paginas: serializer.fromJson<int?>(json['paginas']),
      ultimaPagina: serializer.fromJson<int>(json['ultimaPagina']),
      abiertoEn: serializer.fromJson<DateTime?>(json['abiertoEn']),
      anadidoEn: serializer.fromJson<DateTime>(json['anadidoEn']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'actualizadoEn': serializer.toJson<DateTime>(actualizadoEn),
      'borrado': serializer.toJson<bool>(borrado),
      'nombre': serializer.toJson<String>(nombre),
      'extension': serializer.toJson<String>(extension),
      'tamano': serializer.toJson<int>(tamano),
      'asignaturaId': serializer.toJson<String?>(asignaturaId),
      'carpetaId': serializer.toJson<String?>(carpetaId),
      'temaId': serializer.toJson<String?>(temaId),
      'huella': serializer.toJson<String?>(huella),
      'paginas': serializer.toJson<int?>(paginas),
      'ultimaPagina': serializer.toJson<int>(ultimaPagina),
      'abiertoEn': serializer.toJson<DateTime?>(abiertoEn),
      'anadidoEn': serializer.toJson<DateTime>(anadidoEn),
    };
  }

  FilaArchivo copyWith({
    String? id,
    DateTime? actualizadoEn,
    bool? borrado,
    String? nombre,
    String? extension,
    int? tamano,
    Value<String?> asignaturaId = const Value.absent(),
    Value<String?> carpetaId = const Value.absent(),
    Value<String?> temaId = const Value.absent(),
    Value<String?> huella = const Value.absent(),
    Value<int?> paginas = const Value.absent(),
    int? ultimaPagina,
    Value<DateTime?> abiertoEn = const Value.absent(),
    DateTime? anadidoEn,
  }) => FilaArchivo(
    id: id ?? this.id,
    actualizadoEn: actualizadoEn ?? this.actualizadoEn,
    borrado: borrado ?? this.borrado,
    nombre: nombre ?? this.nombre,
    extension: extension ?? this.extension,
    tamano: tamano ?? this.tamano,
    asignaturaId: asignaturaId.present ? asignaturaId.value : this.asignaturaId,
    carpetaId: carpetaId.present ? carpetaId.value : this.carpetaId,
    temaId: temaId.present ? temaId.value : this.temaId,
    huella: huella.present ? huella.value : this.huella,
    paginas: paginas.present ? paginas.value : this.paginas,
    ultimaPagina: ultimaPagina ?? this.ultimaPagina,
    abiertoEn: abiertoEn.present ? abiertoEn.value : this.abiertoEn,
    anadidoEn: anadidoEn ?? this.anadidoEn,
  );
  FilaArchivo copyWithCompanion(ArchivosCompanion data) {
    return FilaArchivo(
      id: data.id.present ? data.id.value : this.id,
      actualizadoEn: data.actualizadoEn.present
          ? data.actualizadoEn.value
          : this.actualizadoEn,
      borrado: data.borrado.present ? data.borrado.value : this.borrado,
      nombre: data.nombre.present ? data.nombre.value : this.nombre,
      extension: data.extension.present ? data.extension.value : this.extension,
      tamano: data.tamano.present ? data.tamano.value : this.tamano,
      asignaturaId: data.asignaturaId.present
          ? data.asignaturaId.value
          : this.asignaturaId,
      carpetaId: data.carpetaId.present ? data.carpetaId.value : this.carpetaId,
      temaId: data.temaId.present ? data.temaId.value : this.temaId,
      huella: data.huella.present ? data.huella.value : this.huella,
      paginas: data.paginas.present ? data.paginas.value : this.paginas,
      ultimaPagina: data.ultimaPagina.present
          ? data.ultimaPagina.value
          : this.ultimaPagina,
      abiertoEn: data.abiertoEn.present ? data.abiertoEn.value : this.abiertoEn,
      anadidoEn: data.anadidoEn.present ? data.anadidoEn.value : this.anadidoEn,
    );
  }

  @override
  String toString() {
    return (StringBuffer('FilaArchivo(')
          ..write('id: $id, ')
          ..write('actualizadoEn: $actualizadoEn, ')
          ..write('borrado: $borrado, ')
          ..write('nombre: $nombre, ')
          ..write('extension: $extension, ')
          ..write('tamano: $tamano, ')
          ..write('asignaturaId: $asignaturaId, ')
          ..write('carpetaId: $carpetaId, ')
          ..write('temaId: $temaId, ')
          ..write('huella: $huella, ')
          ..write('paginas: $paginas, ')
          ..write('ultimaPagina: $ultimaPagina, ')
          ..write('abiertoEn: $abiertoEn, ')
          ..write('anadidoEn: $anadidoEn')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    actualizadoEn,
    borrado,
    nombre,
    extension,
    tamano,
    asignaturaId,
    carpetaId,
    temaId,
    huella,
    paginas,
    ultimaPagina,
    abiertoEn,
    anadidoEn,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is FilaArchivo &&
          other.id == this.id &&
          other.actualizadoEn == this.actualizadoEn &&
          other.borrado == this.borrado &&
          other.nombre == this.nombre &&
          other.extension == this.extension &&
          other.tamano == this.tamano &&
          other.asignaturaId == this.asignaturaId &&
          other.carpetaId == this.carpetaId &&
          other.temaId == this.temaId &&
          other.huella == this.huella &&
          other.paginas == this.paginas &&
          other.ultimaPagina == this.ultimaPagina &&
          other.abiertoEn == this.abiertoEn &&
          other.anadidoEn == this.anadidoEn);
}

class ArchivosCompanion extends UpdateCompanion<FilaArchivo> {
  final Value<String> id;
  final Value<DateTime> actualizadoEn;
  final Value<bool> borrado;
  final Value<String> nombre;
  final Value<String> extension;
  final Value<int> tamano;
  final Value<String?> asignaturaId;
  final Value<String?> carpetaId;
  final Value<String?> temaId;
  final Value<String?> huella;
  final Value<int?> paginas;
  final Value<int> ultimaPagina;
  final Value<DateTime?> abiertoEn;
  final Value<DateTime> anadidoEn;
  final Value<int> rowid;
  const ArchivosCompanion({
    this.id = const Value.absent(),
    this.actualizadoEn = const Value.absent(),
    this.borrado = const Value.absent(),
    this.nombre = const Value.absent(),
    this.extension = const Value.absent(),
    this.tamano = const Value.absent(),
    this.asignaturaId = const Value.absent(),
    this.carpetaId = const Value.absent(),
    this.temaId = const Value.absent(),
    this.huella = const Value.absent(),
    this.paginas = const Value.absent(),
    this.ultimaPagina = const Value.absent(),
    this.abiertoEn = const Value.absent(),
    this.anadidoEn = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ArchivosCompanion.insert({
    required String id,
    this.actualizadoEn = const Value.absent(),
    this.borrado = const Value.absent(),
    required String nombre,
    required String extension,
    this.tamano = const Value.absent(),
    this.asignaturaId = const Value.absent(),
    this.carpetaId = const Value.absent(),
    this.temaId = const Value.absent(),
    this.huella = const Value.absent(),
    this.paginas = const Value.absent(),
    this.ultimaPagina = const Value.absent(),
    this.abiertoEn = const Value.absent(),
    this.anadidoEn = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       nombre = Value(nombre),
       extension = Value(extension);
  static Insertable<FilaArchivo> custom({
    Expression<String>? id,
    Expression<DateTime>? actualizadoEn,
    Expression<bool>? borrado,
    Expression<String>? nombre,
    Expression<String>? extension,
    Expression<int>? tamano,
    Expression<String>? asignaturaId,
    Expression<String>? carpetaId,
    Expression<String>? temaId,
    Expression<String>? huella,
    Expression<int>? paginas,
    Expression<int>? ultimaPagina,
    Expression<DateTime>? abiertoEn,
    Expression<DateTime>? anadidoEn,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (actualizadoEn != null) 'actualizado_en': actualizadoEn,
      if (borrado != null) 'borrado': borrado,
      if (nombre != null) 'nombre': nombre,
      if (extension != null) 'extension': extension,
      if (tamano != null) 'tamano': tamano,
      if (asignaturaId != null) 'asignatura_id': asignaturaId,
      if (carpetaId != null) 'carpeta_id': carpetaId,
      if (temaId != null) 'tema_id': temaId,
      if (huella != null) 'huella': huella,
      if (paginas != null) 'paginas': paginas,
      if (ultimaPagina != null) 'ultima_pagina': ultimaPagina,
      if (abiertoEn != null) 'abierto_en': abiertoEn,
      if (anadidoEn != null) 'anadido_en': anadidoEn,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ArchivosCompanion copyWith({
    Value<String>? id,
    Value<DateTime>? actualizadoEn,
    Value<bool>? borrado,
    Value<String>? nombre,
    Value<String>? extension,
    Value<int>? tamano,
    Value<String?>? asignaturaId,
    Value<String?>? carpetaId,
    Value<String?>? temaId,
    Value<String?>? huella,
    Value<int?>? paginas,
    Value<int>? ultimaPagina,
    Value<DateTime?>? abiertoEn,
    Value<DateTime>? anadidoEn,
    Value<int>? rowid,
  }) {
    return ArchivosCompanion(
      id: id ?? this.id,
      actualizadoEn: actualizadoEn ?? this.actualizadoEn,
      borrado: borrado ?? this.borrado,
      nombre: nombre ?? this.nombre,
      extension: extension ?? this.extension,
      tamano: tamano ?? this.tamano,
      asignaturaId: asignaturaId ?? this.asignaturaId,
      carpetaId: carpetaId ?? this.carpetaId,
      temaId: temaId ?? this.temaId,
      huella: huella ?? this.huella,
      paginas: paginas ?? this.paginas,
      ultimaPagina: ultimaPagina ?? this.ultimaPagina,
      abiertoEn: abiertoEn ?? this.abiertoEn,
      anadidoEn: anadidoEn ?? this.anadidoEn,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (actualizadoEn.present) {
      map['actualizado_en'] = Variable<DateTime>(actualizadoEn.value);
    }
    if (borrado.present) {
      map['borrado'] = Variable<bool>(borrado.value);
    }
    if (nombre.present) {
      map['nombre'] = Variable<String>(nombre.value);
    }
    if (extension.present) {
      map['extension'] = Variable<String>(extension.value);
    }
    if (tamano.present) {
      map['tamano'] = Variable<int>(tamano.value);
    }
    if (asignaturaId.present) {
      map['asignatura_id'] = Variable<String>(asignaturaId.value);
    }
    if (carpetaId.present) {
      map['carpeta_id'] = Variable<String>(carpetaId.value);
    }
    if (temaId.present) {
      map['tema_id'] = Variable<String>(temaId.value);
    }
    if (huella.present) {
      map['huella'] = Variable<String>(huella.value);
    }
    if (paginas.present) {
      map['paginas'] = Variable<int>(paginas.value);
    }
    if (ultimaPagina.present) {
      map['ultima_pagina'] = Variable<int>(ultimaPagina.value);
    }
    if (abiertoEn.present) {
      map['abierto_en'] = Variable<DateTime>(abiertoEn.value);
    }
    if (anadidoEn.present) {
      map['anadido_en'] = Variable<DateTime>(anadidoEn.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ArchivosCompanion(')
          ..write('id: $id, ')
          ..write('actualizadoEn: $actualizadoEn, ')
          ..write('borrado: $borrado, ')
          ..write('nombre: $nombre, ')
          ..write('extension: $extension, ')
          ..write('tamano: $tamano, ')
          ..write('asignaturaId: $asignaturaId, ')
          ..write('carpetaId: $carpetaId, ')
          ..write('temaId: $temaId, ')
          ..write('huella: $huella, ')
          ..write('paginas: $paginas, ')
          ..write('ultimaPagina: $ultimaPagina, ')
          ..write('abiertoEn: $abiertoEn, ')
          ..write('anadidoEn: $anadidoEn, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $AnotacionesTable extends Anotaciones
    with TableInfo<$AnotacionesTable, FilaAnotacion> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AnotacionesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _actualizadoEnMeta = const VerificationMeta(
    'actualizadoEn',
  );
  @override
  late final GeneratedColumn<DateTime> actualizadoEn =
      GeneratedColumn<DateTime>(
        'actualizado_en',
        aliasedName,
        false,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
        defaultValue: currentDateAndTime,
      );
  static const VerificationMeta _borradoMeta = const VerificationMeta(
    'borrado',
  );
  @override
  late final GeneratedColumn<bool> borrado = GeneratedColumn<bool>(
    'borrado',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("borrado" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _archivoIdMeta = const VerificationMeta(
    'archivoId',
  );
  @override
  late final GeneratedColumn<String> archivoId = GeneratedColumn<String>(
    'archivo_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _paginaMeta = const VerificationMeta('pagina');
  @override
  late final GeneratedColumn<int> pagina = GeneratedColumn<int>(
    'pagina',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _tipoMeta = const VerificationMeta('tipo');
  @override
  late final GeneratedColumn<String> tipo = GeneratedColumn<String>(
    'tipo',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _colorMeta = const VerificationMeta('color');
  @override
  late final GeneratedColumn<int> color = GeneratedColumn<int>(
    'color',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _grosorMeta = const VerificationMeta('grosor');
  @override
  late final GeneratedColumn<double> grosor = GeneratedColumn<double>(
    'grosor',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _datosMeta = const VerificationMeta('datos');
  @override
  late final GeneratedColumn<String> datos = GeneratedColumn<String>(
    'datos',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _textoMeta = const VerificationMeta('texto');
  @override
  late final GeneratedColumn<String> texto = GeneratedColumn<String>(
    'texto',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _creadaEnMeta = const VerificationMeta(
    'creadaEn',
  );
  @override
  late final GeneratedColumn<DateTime> creadaEn = GeneratedColumn<DateTime>(
    'creada_en',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    actualizadoEn,
    borrado,
    archivoId,
    pagina,
    tipo,
    color,
    grosor,
    datos,
    texto,
    creadaEn,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'anotaciones';
  @override
  VerificationContext validateIntegrity(
    Insertable<FilaAnotacion> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('actualizado_en')) {
      context.handle(
        _actualizadoEnMeta,
        actualizadoEn.isAcceptableOrUnknown(
          data['actualizado_en']!,
          _actualizadoEnMeta,
        ),
      );
    }
    if (data.containsKey('borrado')) {
      context.handle(
        _borradoMeta,
        borrado.isAcceptableOrUnknown(data['borrado']!, _borradoMeta),
      );
    }
    if (data.containsKey('archivo_id')) {
      context.handle(
        _archivoIdMeta,
        archivoId.isAcceptableOrUnknown(data['archivo_id']!, _archivoIdMeta),
      );
    } else if (isInserting) {
      context.missing(_archivoIdMeta);
    }
    if (data.containsKey('pagina')) {
      context.handle(
        _paginaMeta,
        pagina.isAcceptableOrUnknown(data['pagina']!, _paginaMeta),
      );
    } else if (isInserting) {
      context.missing(_paginaMeta);
    }
    if (data.containsKey('tipo')) {
      context.handle(
        _tipoMeta,
        tipo.isAcceptableOrUnknown(data['tipo']!, _tipoMeta),
      );
    } else if (isInserting) {
      context.missing(_tipoMeta);
    }
    if (data.containsKey('color')) {
      context.handle(
        _colorMeta,
        color.isAcceptableOrUnknown(data['color']!, _colorMeta),
      );
    } else if (isInserting) {
      context.missing(_colorMeta);
    }
    if (data.containsKey('grosor')) {
      context.handle(
        _grosorMeta,
        grosor.isAcceptableOrUnknown(data['grosor']!, _grosorMeta),
      );
    }
    if (data.containsKey('datos')) {
      context.handle(
        _datosMeta,
        datos.isAcceptableOrUnknown(data['datos']!, _datosMeta),
      );
    } else if (isInserting) {
      context.missing(_datosMeta);
    }
    if (data.containsKey('texto')) {
      context.handle(
        _textoMeta,
        texto.isAcceptableOrUnknown(data['texto']!, _textoMeta),
      );
    }
    if (data.containsKey('creada_en')) {
      context.handle(
        _creadaEnMeta,
        creadaEn.isAcceptableOrUnknown(data['creada_en']!, _creadaEnMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  FilaAnotacion map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return FilaAnotacion(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      actualizadoEn: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}actualizado_en'],
      )!,
      borrado: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}borrado'],
      )!,
      archivoId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}archivo_id'],
      )!,
      pagina: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}pagina'],
      )!,
      tipo: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tipo'],
      )!,
      color: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}color'],
      )!,
      grosor: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}grosor'],
      )!,
      datos: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}datos'],
      )!,
      texto: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}texto'],
      ),
      creadaEn: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}creada_en'],
      )!,
    );
  }

  @override
  $AnotacionesTable createAlias(String alias) {
    return $AnotacionesTable(attachedDatabase, alias);
  }
}

class FilaAnotacion extends DataClass implements Insertable<FilaAnotacion> {
  final String id;
  final DateTime actualizadoEn;
  final bool borrado;
  final String archivoId;

  /// Página, empezando en 1.
  final int pagina;

  /// 'subrayado' (texto marcado), 'boli' o 'rotulador' (a mano).
  final String tipo;

  /// Color (ARGB).
  final int color;

  /// Grosor del trazo, en puntos de la página.
  final double grosor;

  /// JSON con los rectángulos del subrayado o los puntos del trazo (ver Anotacion).
  final String datos;

  /// El texto subrayado (para la lista de subrayados y para copiarlo).
  final String? texto;
  final DateTime creadaEn;
  const FilaAnotacion({
    required this.id,
    required this.actualizadoEn,
    required this.borrado,
    required this.archivoId,
    required this.pagina,
    required this.tipo,
    required this.color,
    required this.grosor,
    required this.datos,
    this.texto,
    required this.creadaEn,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['actualizado_en'] = Variable<DateTime>(actualizadoEn);
    map['borrado'] = Variable<bool>(borrado);
    map['archivo_id'] = Variable<String>(archivoId);
    map['pagina'] = Variable<int>(pagina);
    map['tipo'] = Variable<String>(tipo);
    map['color'] = Variable<int>(color);
    map['grosor'] = Variable<double>(grosor);
    map['datos'] = Variable<String>(datos);
    if (!nullToAbsent || texto != null) {
      map['texto'] = Variable<String>(texto);
    }
    map['creada_en'] = Variable<DateTime>(creadaEn);
    return map;
  }

  AnotacionesCompanion toCompanion(bool nullToAbsent) {
    return AnotacionesCompanion(
      id: Value(id),
      actualizadoEn: Value(actualizadoEn),
      borrado: Value(borrado),
      archivoId: Value(archivoId),
      pagina: Value(pagina),
      tipo: Value(tipo),
      color: Value(color),
      grosor: Value(grosor),
      datos: Value(datos),
      texto: texto == null && nullToAbsent
          ? const Value.absent()
          : Value(texto),
      creadaEn: Value(creadaEn),
    );
  }

  factory FilaAnotacion.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return FilaAnotacion(
      id: serializer.fromJson<String>(json['id']),
      actualizadoEn: serializer.fromJson<DateTime>(json['actualizadoEn']),
      borrado: serializer.fromJson<bool>(json['borrado']),
      archivoId: serializer.fromJson<String>(json['archivoId']),
      pagina: serializer.fromJson<int>(json['pagina']),
      tipo: serializer.fromJson<String>(json['tipo']),
      color: serializer.fromJson<int>(json['color']),
      grosor: serializer.fromJson<double>(json['grosor']),
      datos: serializer.fromJson<String>(json['datos']),
      texto: serializer.fromJson<String?>(json['texto']),
      creadaEn: serializer.fromJson<DateTime>(json['creadaEn']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'actualizadoEn': serializer.toJson<DateTime>(actualizadoEn),
      'borrado': serializer.toJson<bool>(borrado),
      'archivoId': serializer.toJson<String>(archivoId),
      'pagina': serializer.toJson<int>(pagina),
      'tipo': serializer.toJson<String>(tipo),
      'color': serializer.toJson<int>(color),
      'grosor': serializer.toJson<double>(grosor),
      'datos': serializer.toJson<String>(datos),
      'texto': serializer.toJson<String?>(texto),
      'creadaEn': serializer.toJson<DateTime>(creadaEn),
    };
  }

  FilaAnotacion copyWith({
    String? id,
    DateTime? actualizadoEn,
    bool? borrado,
    String? archivoId,
    int? pagina,
    String? tipo,
    int? color,
    double? grosor,
    String? datos,
    Value<String?> texto = const Value.absent(),
    DateTime? creadaEn,
  }) => FilaAnotacion(
    id: id ?? this.id,
    actualizadoEn: actualizadoEn ?? this.actualizadoEn,
    borrado: borrado ?? this.borrado,
    archivoId: archivoId ?? this.archivoId,
    pagina: pagina ?? this.pagina,
    tipo: tipo ?? this.tipo,
    color: color ?? this.color,
    grosor: grosor ?? this.grosor,
    datos: datos ?? this.datos,
    texto: texto.present ? texto.value : this.texto,
    creadaEn: creadaEn ?? this.creadaEn,
  );
  FilaAnotacion copyWithCompanion(AnotacionesCompanion data) {
    return FilaAnotacion(
      id: data.id.present ? data.id.value : this.id,
      actualizadoEn: data.actualizadoEn.present
          ? data.actualizadoEn.value
          : this.actualizadoEn,
      borrado: data.borrado.present ? data.borrado.value : this.borrado,
      archivoId: data.archivoId.present ? data.archivoId.value : this.archivoId,
      pagina: data.pagina.present ? data.pagina.value : this.pagina,
      tipo: data.tipo.present ? data.tipo.value : this.tipo,
      color: data.color.present ? data.color.value : this.color,
      grosor: data.grosor.present ? data.grosor.value : this.grosor,
      datos: data.datos.present ? data.datos.value : this.datos,
      texto: data.texto.present ? data.texto.value : this.texto,
      creadaEn: data.creadaEn.present ? data.creadaEn.value : this.creadaEn,
    );
  }

  @override
  String toString() {
    return (StringBuffer('FilaAnotacion(')
          ..write('id: $id, ')
          ..write('actualizadoEn: $actualizadoEn, ')
          ..write('borrado: $borrado, ')
          ..write('archivoId: $archivoId, ')
          ..write('pagina: $pagina, ')
          ..write('tipo: $tipo, ')
          ..write('color: $color, ')
          ..write('grosor: $grosor, ')
          ..write('datos: $datos, ')
          ..write('texto: $texto, ')
          ..write('creadaEn: $creadaEn')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    actualizadoEn,
    borrado,
    archivoId,
    pagina,
    tipo,
    color,
    grosor,
    datos,
    texto,
    creadaEn,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is FilaAnotacion &&
          other.id == this.id &&
          other.actualizadoEn == this.actualizadoEn &&
          other.borrado == this.borrado &&
          other.archivoId == this.archivoId &&
          other.pagina == this.pagina &&
          other.tipo == this.tipo &&
          other.color == this.color &&
          other.grosor == this.grosor &&
          other.datos == this.datos &&
          other.texto == this.texto &&
          other.creadaEn == this.creadaEn);
}

class AnotacionesCompanion extends UpdateCompanion<FilaAnotacion> {
  final Value<String> id;
  final Value<DateTime> actualizadoEn;
  final Value<bool> borrado;
  final Value<String> archivoId;
  final Value<int> pagina;
  final Value<String> tipo;
  final Value<int> color;
  final Value<double> grosor;
  final Value<String> datos;
  final Value<String?> texto;
  final Value<DateTime> creadaEn;
  final Value<int> rowid;
  const AnotacionesCompanion({
    this.id = const Value.absent(),
    this.actualizadoEn = const Value.absent(),
    this.borrado = const Value.absent(),
    this.archivoId = const Value.absent(),
    this.pagina = const Value.absent(),
    this.tipo = const Value.absent(),
    this.color = const Value.absent(),
    this.grosor = const Value.absent(),
    this.datos = const Value.absent(),
    this.texto = const Value.absent(),
    this.creadaEn = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AnotacionesCompanion.insert({
    required String id,
    this.actualizadoEn = const Value.absent(),
    this.borrado = const Value.absent(),
    required String archivoId,
    required int pagina,
    required String tipo,
    required int color,
    this.grosor = const Value.absent(),
    required String datos,
    this.texto = const Value.absent(),
    this.creadaEn = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       archivoId = Value(archivoId),
       pagina = Value(pagina),
       tipo = Value(tipo),
       color = Value(color),
       datos = Value(datos);
  static Insertable<FilaAnotacion> custom({
    Expression<String>? id,
    Expression<DateTime>? actualizadoEn,
    Expression<bool>? borrado,
    Expression<String>? archivoId,
    Expression<int>? pagina,
    Expression<String>? tipo,
    Expression<int>? color,
    Expression<double>? grosor,
    Expression<String>? datos,
    Expression<String>? texto,
    Expression<DateTime>? creadaEn,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (actualizadoEn != null) 'actualizado_en': actualizadoEn,
      if (borrado != null) 'borrado': borrado,
      if (archivoId != null) 'archivo_id': archivoId,
      if (pagina != null) 'pagina': pagina,
      if (tipo != null) 'tipo': tipo,
      if (color != null) 'color': color,
      if (grosor != null) 'grosor': grosor,
      if (datos != null) 'datos': datos,
      if (texto != null) 'texto': texto,
      if (creadaEn != null) 'creada_en': creadaEn,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AnotacionesCompanion copyWith({
    Value<String>? id,
    Value<DateTime>? actualizadoEn,
    Value<bool>? borrado,
    Value<String>? archivoId,
    Value<int>? pagina,
    Value<String>? tipo,
    Value<int>? color,
    Value<double>? grosor,
    Value<String>? datos,
    Value<String?>? texto,
    Value<DateTime>? creadaEn,
    Value<int>? rowid,
  }) {
    return AnotacionesCompanion(
      id: id ?? this.id,
      actualizadoEn: actualizadoEn ?? this.actualizadoEn,
      borrado: borrado ?? this.borrado,
      archivoId: archivoId ?? this.archivoId,
      pagina: pagina ?? this.pagina,
      tipo: tipo ?? this.tipo,
      color: color ?? this.color,
      grosor: grosor ?? this.grosor,
      datos: datos ?? this.datos,
      texto: texto ?? this.texto,
      creadaEn: creadaEn ?? this.creadaEn,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (actualizadoEn.present) {
      map['actualizado_en'] = Variable<DateTime>(actualizadoEn.value);
    }
    if (borrado.present) {
      map['borrado'] = Variable<bool>(borrado.value);
    }
    if (archivoId.present) {
      map['archivo_id'] = Variable<String>(archivoId.value);
    }
    if (pagina.present) {
      map['pagina'] = Variable<int>(pagina.value);
    }
    if (tipo.present) {
      map['tipo'] = Variable<String>(tipo.value);
    }
    if (color.present) {
      map['color'] = Variable<int>(color.value);
    }
    if (grosor.present) {
      map['grosor'] = Variable<double>(grosor.value);
    }
    if (datos.present) {
      map['datos'] = Variable<String>(datos.value);
    }
    if (texto.present) {
      map['texto'] = Variable<String>(texto.value);
    }
    if (creadaEn.present) {
      map['creada_en'] = Variable<DateTime>(creadaEn.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AnotacionesCompanion(')
          ..write('id: $id, ')
          ..write('actualizadoEn: $actualizadoEn, ')
          ..write('borrado: $borrado, ')
          ..write('archivoId: $archivoId, ')
          ..write('pagina: $pagina, ')
          ..write('tipo: $tipo, ')
          ..write('color: $color, ')
          ..write('grosor: $grosor, ')
          ..write('datos: $datos, ')
          ..write('texto: $texto, ')
          ..write('creadaEn: $creadaEn, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $DiarioClaseTable extends DiarioClase
    with TableInfo<$DiarioClaseTable, FilaDiarioClase> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DiarioClaseTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _actualizadoEnMeta = const VerificationMeta(
    'actualizadoEn',
  );
  @override
  late final GeneratedColumn<DateTime> actualizadoEn =
      GeneratedColumn<DateTime>(
        'actualizado_en',
        aliasedName,
        false,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
        defaultValue: currentDateAndTime,
      );
  static const VerificationMeta _borradoMeta = const VerificationMeta(
    'borrado',
  );
  @override
  late final GeneratedColumn<bool> borrado = GeneratedColumn<bool>(
    'borrado',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("borrado" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _asignaturaIdMeta = const VerificationMeta(
    'asignaturaId',
  );
  @override
  late final GeneratedColumn<String> asignaturaId = GeneratedColumn<String>(
    'asignatura_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _fechaMeta = const VerificationMeta('fecha');
  @override
  late final GeneratedColumn<DateTime> fecha = GeneratedColumn<DateTime>(
    'fecha',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _textoMeta = const VerificationMeta('texto');
  @override
  late final GeneratedColumn<String> texto = GeneratedColumn<String>(
    'texto',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    actualizadoEn,
    borrado,
    asignaturaId,
    fecha,
    texto,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'diario_clase';
  @override
  VerificationContext validateIntegrity(
    Insertable<FilaDiarioClase> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('actualizado_en')) {
      context.handle(
        _actualizadoEnMeta,
        actualizadoEn.isAcceptableOrUnknown(
          data['actualizado_en']!,
          _actualizadoEnMeta,
        ),
      );
    }
    if (data.containsKey('borrado')) {
      context.handle(
        _borradoMeta,
        borrado.isAcceptableOrUnknown(data['borrado']!, _borradoMeta),
      );
    }
    if (data.containsKey('asignatura_id')) {
      context.handle(
        _asignaturaIdMeta,
        asignaturaId.isAcceptableOrUnknown(
          data['asignatura_id']!,
          _asignaturaIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_asignaturaIdMeta);
    }
    if (data.containsKey('fecha')) {
      context.handle(
        _fechaMeta,
        fecha.isAcceptableOrUnknown(data['fecha']!, _fechaMeta),
      );
    } else if (isInserting) {
      context.missing(_fechaMeta);
    }
    if (data.containsKey('texto')) {
      context.handle(
        _textoMeta,
        texto.isAcceptableOrUnknown(data['texto']!, _textoMeta),
      );
    } else if (isInserting) {
      context.missing(_textoMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  FilaDiarioClase map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return FilaDiarioClase(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      actualizadoEn: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}actualizado_en'],
      )!,
      borrado: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}borrado'],
      )!,
      asignaturaId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}asignatura_id'],
      )!,
      fecha: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}fecha'],
      )!,
      texto: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}texto'],
      )!,
    );
  }

  @override
  $DiarioClaseTable createAlias(String alias) {
    return $DiarioClaseTable(attachedDatabase, alias);
  }
}

class FilaDiarioClase extends DataClass implements Insertable<FilaDiarioClase> {
  final String id;
  final DateTime actualizadoEn;
  final bool borrado;
  final String asignaturaId;

  /// El día de la clase (sin hora).
  final DateTime fecha;
  final String texto;
  const FilaDiarioClase({
    required this.id,
    required this.actualizadoEn,
    required this.borrado,
    required this.asignaturaId,
    required this.fecha,
    required this.texto,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['actualizado_en'] = Variable<DateTime>(actualizadoEn);
    map['borrado'] = Variable<bool>(borrado);
    map['asignatura_id'] = Variable<String>(asignaturaId);
    map['fecha'] = Variable<DateTime>(fecha);
    map['texto'] = Variable<String>(texto);
    return map;
  }

  DiarioClaseCompanion toCompanion(bool nullToAbsent) {
    return DiarioClaseCompanion(
      id: Value(id),
      actualizadoEn: Value(actualizadoEn),
      borrado: Value(borrado),
      asignaturaId: Value(asignaturaId),
      fecha: Value(fecha),
      texto: Value(texto),
    );
  }

  factory FilaDiarioClase.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return FilaDiarioClase(
      id: serializer.fromJson<String>(json['id']),
      actualizadoEn: serializer.fromJson<DateTime>(json['actualizadoEn']),
      borrado: serializer.fromJson<bool>(json['borrado']),
      asignaturaId: serializer.fromJson<String>(json['asignaturaId']),
      fecha: serializer.fromJson<DateTime>(json['fecha']),
      texto: serializer.fromJson<String>(json['texto']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'actualizadoEn': serializer.toJson<DateTime>(actualizadoEn),
      'borrado': serializer.toJson<bool>(borrado),
      'asignaturaId': serializer.toJson<String>(asignaturaId),
      'fecha': serializer.toJson<DateTime>(fecha),
      'texto': serializer.toJson<String>(texto),
    };
  }

  FilaDiarioClase copyWith({
    String? id,
    DateTime? actualizadoEn,
    bool? borrado,
    String? asignaturaId,
    DateTime? fecha,
    String? texto,
  }) => FilaDiarioClase(
    id: id ?? this.id,
    actualizadoEn: actualizadoEn ?? this.actualizadoEn,
    borrado: borrado ?? this.borrado,
    asignaturaId: asignaturaId ?? this.asignaturaId,
    fecha: fecha ?? this.fecha,
    texto: texto ?? this.texto,
  );
  FilaDiarioClase copyWithCompanion(DiarioClaseCompanion data) {
    return FilaDiarioClase(
      id: data.id.present ? data.id.value : this.id,
      actualizadoEn: data.actualizadoEn.present
          ? data.actualizadoEn.value
          : this.actualizadoEn,
      borrado: data.borrado.present ? data.borrado.value : this.borrado,
      asignaturaId: data.asignaturaId.present
          ? data.asignaturaId.value
          : this.asignaturaId,
      fecha: data.fecha.present ? data.fecha.value : this.fecha,
      texto: data.texto.present ? data.texto.value : this.texto,
    );
  }

  @override
  String toString() {
    return (StringBuffer('FilaDiarioClase(')
          ..write('id: $id, ')
          ..write('actualizadoEn: $actualizadoEn, ')
          ..write('borrado: $borrado, ')
          ..write('asignaturaId: $asignaturaId, ')
          ..write('fecha: $fecha, ')
          ..write('texto: $texto')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, actualizadoEn, borrado, asignaturaId, fecha, texto);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is FilaDiarioClase &&
          other.id == this.id &&
          other.actualizadoEn == this.actualizadoEn &&
          other.borrado == this.borrado &&
          other.asignaturaId == this.asignaturaId &&
          other.fecha == this.fecha &&
          other.texto == this.texto);
}

class DiarioClaseCompanion extends UpdateCompanion<FilaDiarioClase> {
  final Value<String> id;
  final Value<DateTime> actualizadoEn;
  final Value<bool> borrado;
  final Value<String> asignaturaId;
  final Value<DateTime> fecha;
  final Value<String> texto;
  final Value<int> rowid;
  const DiarioClaseCompanion({
    this.id = const Value.absent(),
    this.actualizadoEn = const Value.absent(),
    this.borrado = const Value.absent(),
    this.asignaturaId = const Value.absent(),
    this.fecha = const Value.absent(),
    this.texto = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  DiarioClaseCompanion.insert({
    required String id,
    this.actualizadoEn = const Value.absent(),
    this.borrado = const Value.absent(),
    required String asignaturaId,
    required DateTime fecha,
    required String texto,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       asignaturaId = Value(asignaturaId),
       fecha = Value(fecha),
       texto = Value(texto);
  static Insertable<FilaDiarioClase> custom({
    Expression<String>? id,
    Expression<DateTime>? actualizadoEn,
    Expression<bool>? borrado,
    Expression<String>? asignaturaId,
    Expression<DateTime>? fecha,
    Expression<String>? texto,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (actualizadoEn != null) 'actualizado_en': actualizadoEn,
      if (borrado != null) 'borrado': borrado,
      if (asignaturaId != null) 'asignatura_id': asignaturaId,
      if (fecha != null) 'fecha': fecha,
      if (texto != null) 'texto': texto,
      if (rowid != null) 'rowid': rowid,
    });
  }

  DiarioClaseCompanion copyWith({
    Value<String>? id,
    Value<DateTime>? actualizadoEn,
    Value<bool>? borrado,
    Value<String>? asignaturaId,
    Value<DateTime>? fecha,
    Value<String>? texto,
    Value<int>? rowid,
  }) {
    return DiarioClaseCompanion(
      id: id ?? this.id,
      actualizadoEn: actualizadoEn ?? this.actualizadoEn,
      borrado: borrado ?? this.borrado,
      asignaturaId: asignaturaId ?? this.asignaturaId,
      fecha: fecha ?? this.fecha,
      texto: texto ?? this.texto,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (actualizadoEn.present) {
      map['actualizado_en'] = Variable<DateTime>(actualizadoEn.value);
    }
    if (borrado.present) {
      map['borrado'] = Variable<bool>(borrado.value);
    }
    if (asignaturaId.present) {
      map['asignatura_id'] = Variable<String>(asignaturaId.value);
    }
    if (fecha.present) {
      map['fecha'] = Variable<DateTime>(fecha.value);
    }
    if (texto.present) {
      map['texto'] = Variable<String>(texto.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DiarioClaseCompanion(')
          ..write('id: $id, ')
          ..write('actualizadoEn: $actualizadoEn, ')
          ..write('borrado: $borrado, ')
          ..write('asignaturaId: $asignaturaId, ')
          ..write('fecha: $fecha, ')
          ..write('texto: $texto, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PlanesTable extends Planes with TableInfo<$PlanesTable, FilaPlan> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PlanesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _actualizadoEnMeta = const VerificationMeta(
    'actualizadoEn',
  );
  @override
  late final GeneratedColumn<DateTime> actualizadoEn =
      GeneratedColumn<DateTime>(
        'actualizado_en',
        aliasedName,
        false,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
        defaultValue: currentDateAndTime,
      );
  static const VerificationMeta _borradoMeta = const VerificationMeta(
    'borrado',
  );
  @override
  late final GeneratedColumn<bool> borrado = GeneratedColumn<bool>(
    'borrado',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("borrado" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _tipoMeta = const VerificationMeta('tipo');
  @override
  late final GeneratedColumn<String> tipo = GeneratedColumn<String>(
    'tipo',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _claveMeta = const VerificationMeta('clave');
  @override
  late final GeneratedColumn<String> clave = GeneratedColumn<String>(
    'clave',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _textoMeta = const VerificationMeta('texto');
  @override
  late final GeneratedColumn<String> texto = GeneratedColumn<String>(
    'texto',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _valorMeta = const VerificationMeta('valor');
  @override
  late final GeneratedColumn<int> valor = GeneratedColumn<int>(
    'valor',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _datosMeta = const VerificationMeta('datos');
  @override
  late final GeneratedColumn<String> datos = GeneratedColumn<String>(
    'datos',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('{}'),
  );
  static const VerificationMeta _hechoMeta = const VerificationMeta('hecho');
  @override
  late final GeneratedColumn<bool> hecho = GeneratedColumn<bool>(
    'hecho',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("hecho" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _ordenMeta = const VerificationMeta('orden');
  @override
  late final GeneratedColumn<int> orden = GeneratedColumn<int>(
    'orden',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _creadoMeta = const VerificationMeta('creado');
  @override
  late final GeneratedColumn<DateTime> creado = GeneratedColumn<DateTime>(
    'creado',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    actualizadoEn,
    borrado,
    tipo,
    clave,
    texto,
    valor,
    datos,
    hecho,
    orden,
    creado,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'planes';
  @override
  VerificationContext validateIntegrity(
    Insertable<FilaPlan> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('actualizado_en')) {
      context.handle(
        _actualizadoEnMeta,
        actualizadoEn.isAcceptableOrUnknown(
          data['actualizado_en']!,
          _actualizadoEnMeta,
        ),
      );
    }
    if (data.containsKey('borrado')) {
      context.handle(
        _borradoMeta,
        borrado.isAcceptableOrUnknown(data['borrado']!, _borradoMeta),
      );
    }
    if (data.containsKey('tipo')) {
      context.handle(
        _tipoMeta,
        tipo.isAcceptableOrUnknown(data['tipo']!, _tipoMeta),
      );
    } else if (isInserting) {
      context.missing(_tipoMeta);
    }
    if (data.containsKey('clave')) {
      context.handle(
        _claveMeta,
        clave.isAcceptableOrUnknown(data['clave']!, _claveMeta),
      );
    } else if (isInserting) {
      context.missing(_claveMeta);
    }
    if (data.containsKey('texto')) {
      context.handle(
        _textoMeta,
        texto.isAcceptableOrUnknown(data['texto']!, _textoMeta),
      );
    }
    if (data.containsKey('valor')) {
      context.handle(
        _valorMeta,
        valor.isAcceptableOrUnknown(data['valor']!, _valorMeta),
      );
    }
    if (data.containsKey('datos')) {
      context.handle(
        _datosMeta,
        datos.isAcceptableOrUnknown(data['datos']!, _datosMeta),
      );
    }
    if (data.containsKey('hecho')) {
      context.handle(
        _hechoMeta,
        hecho.isAcceptableOrUnknown(data['hecho']!, _hechoMeta),
      );
    }
    if (data.containsKey('orden')) {
      context.handle(
        _ordenMeta,
        orden.isAcceptableOrUnknown(data['orden']!, _ordenMeta),
      );
    }
    if (data.containsKey('creado')) {
      context.handle(
        _creadoMeta,
        creado.isAcceptableOrUnknown(data['creado']!, _creadoMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  FilaPlan map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return FilaPlan(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      actualizadoEn: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}actualizado_en'],
      )!,
      borrado: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}borrado'],
      )!,
      tipo: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tipo'],
      )!,
      clave: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}clave'],
      )!,
      texto: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}texto'],
      )!,
      valor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}valor'],
      ),
      datos: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}datos'],
      )!,
      hecho: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}hecho'],
      )!,
      orden: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}orden'],
      )!,
      creado: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}creado'],
      )!,
    );
  }

  @override
  $PlanesTable createAlias(String alias) {
    return $PlanesTable(attachedDatabase, alias);
  }
}

class FilaPlan extends DataClass implements Insertable<FilaPlan> {
  final String id;
  final DateTime actualizadoEn;
  final bool borrado;

  /// idea, top3, dia, rueda, palabra, semana o carta.
  final String tipo;

  /// El día ('2026-12-23'), la semana ('2026-W52'), el mes ('2026-12') o el año ('2027').
  final String clave;
  final String texto;
  final int? valor;

  /// Lo que no cabe en lo demás, en JSON (las notas de la rueda, lo que llevas de una meta...).
  final String datos;
  final bool hecho;
  final int orden;
  final DateTime creado;
  const FilaPlan({
    required this.id,
    required this.actualizadoEn,
    required this.borrado,
    required this.tipo,
    required this.clave,
    required this.texto,
    this.valor,
    required this.datos,
    required this.hecho,
    required this.orden,
    required this.creado,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['actualizado_en'] = Variable<DateTime>(actualizadoEn);
    map['borrado'] = Variable<bool>(borrado);
    map['tipo'] = Variable<String>(tipo);
    map['clave'] = Variable<String>(clave);
    map['texto'] = Variable<String>(texto);
    if (!nullToAbsent || valor != null) {
      map['valor'] = Variable<int>(valor);
    }
    map['datos'] = Variable<String>(datos);
    map['hecho'] = Variable<bool>(hecho);
    map['orden'] = Variable<int>(orden);
    map['creado'] = Variable<DateTime>(creado);
    return map;
  }

  PlanesCompanion toCompanion(bool nullToAbsent) {
    return PlanesCompanion(
      id: Value(id),
      actualizadoEn: Value(actualizadoEn),
      borrado: Value(borrado),
      tipo: Value(tipo),
      clave: Value(clave),
      texto: Value(texto),
      valor: valor == null && nullToAbsent
          ? const Value.absent()
          : Value(valor),
      datos: Value(datos),
      hecho: Value(hecho),
      orden: Value(orden),
      creado: Value(creado),
    );
  }

  factory FilaPlan.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return FilaPlan(
      id: serializer.fromJson<String>(json['id']),
      actualizadoEn: serializer.fromJson<DateTime>(json['actualizadoEn']),
      borrado: serializer.fromJson<bool>(json['borrado']),
      tipo: serializer.fromJson<String>(json['tipo']),
      clave: serializer.fromJson<String>(json['clave']),
      texto: serializer.fromJson<String>(json['texto']),
      valor: serializer.fromJson<int?>(json['valor']),
      datos: serializer.fromJson<String>(json['datos']),
      hecho: serializer.fromJson<bool>(json['hecho']),
      orden: serializer.fromJson<int>(json['orden']),
      creado: serializer.fromJson<DateTime>(json['creado']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'actualizadoEn': serializer.toJson<DateTime>(actualizadoEn),
      'borrado': serializer.toJson<bool>(borrado),
      'tipo': serializer.toJson<String>(tipo),
      'clave': serializer.toJson<String>(clave),
      'texto': serializer.toJson<String>(texto),
      'valor': serializer.toJson<int?>(valor),
      'datos': serializer.toJson<String>(datos),
      'hecho': serializer.toJson<bool>(hecho),
      'orden': serializer.toJson<int>(orden),
      'creado': serializer.toJson<DateTime>(creado),
    };
  }

  FilaPlan copyWith({
    String? id,
    DateTime? actualizadoEn,
    bool? borrado,
    String? tipo,
    String? clave,
    String? texto,
    Value<int?> valor = const Value.absent(),
    String? datos,
    bool? hecho,
    int? orden,
    DateTime? creado,
  }) => FilaPlan(
    id: id ?? this.id,
    actualizadoEn: actualizadoEn ?? this.actualizadoEn,
    borrado: borrado ?? this.borrado,
    tipo: tipo ?? this.tipo,
    clave: clave ?? this.clave,
    texto: texto ?? this.texto,
    valor: valor.present ? valor.value : this.valor,
    datos: datos ?? this.datos,
    hecho: hecho ?? this.hecho,
    orden: orden ?? this.orden,
    creado: creado ?? this.creado,
  );
  FilaPlan copyWithCompanion(PlanesCompanion data) {
    return FilaPlan(
      id: data.id.present ? data.id.value : this.id,
      actualizadoEn: data.actualizadoEn.present
          ? data.actualizadoEn.value
          : this.actualizadoEn,
      borrado: data.borrado.present ? data.borrado.value : this.borrado,
      tipo: data.tipo.present ? data.tipo.value : this.tipo,
      clave: data.clave.present ? data.clave.value : this.clave,
      texto: data.texto.present ? data.texto.value : this.texto,
      valor: data.valor.present ? data.valor.value : this.valor,
      datos: data.datos.present ? data.datos.value : this.datos,
      hecho: data.hecho.present ? data.hecho.value : this.hecho,
      orden: data.orden.present ? data.orden.value : this.orden,
      creado: data.creado.present ? data.creado.value : this.creado,
    );
  }

  @override
  String toString() {
    return (StringBuffer('FilaPlan(')
          ..write('id: $id, ')
          ..write('actualizadoEn: $actualizadoEn, ')
          ..write('borrado: $borrado, ')
          ..write('tipo: $tipo, ')
          ..write('clave: $clave, ')
          ..write('texto: $texto, ')
          ..write('valor: $valor, ')
          ..write('datos: $datos, ')
          ..write('hecho: $hecho, ')
          ..write('orden: $orden, ')
          ..write('creado: $creado')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    actualizadoEn,
    borrado,
    tipo,
    clave,
    texto,
    valor,
    datos,
    hecho,
    orden,
    creado,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is FilaPlan &&
          other.id == this.id &&
          other.actualizadoEn == this.actualizadoEn &&
          other.borrado == this.borrado &&
          other.tipo == this.tipo &&
          other.clave == this.clave &&
          other.texto == this.texto &&
          other.valor == this.valor &&
          other.datos == this.datos &&
          other.hecho == this.hecho &&
          other.orden == this.orden &&
          other.creado == this.creado);
}

class PlanesCompanion extends UpdateCompanion<FilaPlan> {
  final Value<String> id;
  final Value<DateTime> actualizadoEn;
  final Value<bool> borrado;
  final Value<String> tipo;
  final Value<String> clave;
  final Value<String> texto;
  final Value<int?> valor;
  final Value<String> datos;
  final Value<bool> hecho;
  final Value<int> orden;
  final Value<DateTime> creado;
  final Value<int> rowid;
  const PlanesCompanion({
    this.id = const Value.absent(),
    this.actualizadoEn = const Value.absent(),
    this.borrado = const Value.absent(),
    this.tipo = const Value.absent(),
    this.clave = const Value.absent(),
    this.texto = const Value.absent(),
    this.valor = const Value.absent(),
    this.datos = const Value.absent(),
    this.hecho = const Value.absent(),
    this.orden = const Value.absent(),
    this.creado = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PlanesCompanion.insert({
    required String id,
    this.actualizadoEn = const Value.absent(),
    this.borrado = const Value.absent(),
    required String tipo,
    required String clave,
    this.texto = const Value.absent(),
    this.valor = const Value.absent(),
    this.datos = const Value.absent(),
    this.hecho = const Value.absent(),
    this.orden = const Value.absent(),
    this.creado = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       tipo = Value(tipo),
       clave = Value(clave);
  static Insertable<FilaPlan> custom({
    Expression<String>? id,
    Expression<DateTime>? actualizadoEn,
    Expression<bool>? borrado,
    Expression<String>? tipo,
    Expression<String>? clave,
    Expression<String>? texto,
    Expression<int>? valor,
    Expression<String>? datos,
    Expression<bool>? hecho,
    Expression<int>? orden,
    Expression<DateTime>? creado,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (actualizadoEn != null) 'actualizado_en': actualizadoEn,
      if (borrado != null) 'borrado': borrado,
      if (tipo != null) 'tipo': tipo,
      if (clave != null) 'clave': clave,
      if (texto != null) 'texto': texto,
      if (valor != null) 'valor': valor,
      if (datos != null) 'datos': datos,
      if (hecho != null) 'hecho': hecho,
      if (orden != null) 'orden': orden,
      if (creado != null) 'creado': creado,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PlanesCompanion copyWith({
    Value<String>? id,
    Value<DateTime>? actualizadoEn,
    Value<bool>? borrado,
    Value<String>? tipo,
    Value<String>? clave,
    Value<String>? texto,
    Value<int?>? valor,
    Value<String>? datos,
    Value<bool>? hecho,
    Value<int>? orden,
    Value<DateTime>? creado,
    Value<int>? rowid,
  }) {
    return PlanesCompanion(
      id: id ?? this.id,
      actualizadoEn: actualizadoEn ?? this.actualizadoEn,
      borrado: borrado ?? this.borrado,
      tipo: tipo ?? this.tipo,
      clave: clave ?? this.clave,
      texto: texto ?? this.texto,
      valor: valor ?? this.valor,
      datos: datos ?? this.datos,
      hecho: hecho ?? this.hecho,
      orden: orden ?? this.orden,
      creado: creado ?? this.creado,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (actualizadoEn.present) {
      map['actualizado_en'] = Variable<DateTime>(actualizadoEn.value);
    }
    if (borrado.present) {
      map['borrado'] = Variable<bool>(borrado.value);
    }
    if (tipo.present) {
      map['tipo'] = Variable<String>(tipo.value);
    }
    if (clave.present) {
      map['clave'] = Variable<String>(clave.value);
    }
    if (texto.present) {
      map['texto'] = Variable<String>(texto.value);
    }
    if (valor.present) {
      map['valor'] = Variable<int>(valor.value);
    }
    if (datos.present) {
      map['datos'] = Variable<String>(datos.value);
    }
    if (hecho.present) {
      map['hecho'] = Variable<bool>(hecho.value);
    }
    if (orden.present) {
      map['orden'] = Variable<int>(orden.value);
    }
    if (creado.present) {
      map['creado'] = Variable<DateTime>(creado.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PlanesCompanion(')
          ..write('id: $id, ')
          ..write('actualizadoEn: $actualizadoEn, ')
          ..write('borrado: $borrado, ')
          ..write('tipo: $tipo, ')
          ..write('clave: $clave, ')
          ..write('texto: $texto, ')
          ..write('valor: $valor, ')
          ..write('datos: $datos, ')
          ..write('hecho: $hecho, ')
          ..write('orden: $orden, ')
          ..write('creado: $creado, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $MovimientosCarteraTable extends MovimientosCartera
    with TableInfo<$MovimientosCarteraTable, FilaMovimiento> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MovimientosCarteraTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _actualizadoEnMeta = const VerificationMeta(
    'actualizadoEn',
  );
  @override
  late final GeneratedColumn<DateTime> actualizadoEn =
      GeneratedColumn<DateTime>(
        'actualizado_en',
        aliasedName,
        false,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
        defaultValue: currentDateAndTime,
      );
  static const VerificationMeta _borradoMeta = const VerificationMeta(
    'borrado',
  );
  @override
  late final GeneratedColumn<bool> borrado = GeneratedColumn<bool>(
    'borrado',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("borrado" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _fechaMeta = const VerificationMeta('fecha');
  @override
  late final GeneratedColumn<DateTime> fecha = GeneratedColumn<DateTime>(
    'fecha',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _tipoMeta = const VerificationMeta('tipo');
  @override
  late final GeneratedColumn<String> tipo = GeneratedColumn<String>(
    'tipo',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _minutosMeta = const VerificationMeta(
    'minutos',
  );
  @override
  late final GeneratedColumn<int> minutos = GeneratedColumn<int>(
    'minutos',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _appMeta = const VerificationMeta('app');
  @override
  late final GeneratedColumn<String> app = GeneratedColumn<String>(
    'app',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _motivoMeta = const VerificationMeta('motivo');
  @override
  late final GeneratedColumn<String> motivo = GeneratedColumn<String>(
    'motivo',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    actualizadoEn,
    borrado,
    fecha,
    tipo,
    minutos,
    app,
    motivo,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'movimientos_cartera';
  @override
  VerificationContext validateIntegrity(
    Insertable<FilaMovimiento> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('actualizado_en')) {
      context.handle(
        _actualizadoEnMeta,
        actualizadoEn.isAcceptableOrUnknown(
          data['actualizado_en']!,
          _actualizadoEnMeta,
        ),
      );
    }
    if (data.containsKey('borrado')) {
      context.handle(
        _borradoMeta,
        borrado.isAcceptableOrUnknown(data['borrado']!, _borradoMeta),
      );
    }
    if (data.containsKey('fecha')) {
      context.handle(
        _fechaMeta,
        fecha.isAcceptableOrUnknown(data['fecha']!, _fechaMeta),
      );
    } else if (isInserting) {
      context.missing(_fechaMeta);
    }
    if (data.containsKey('tipo')) {
      context.handle(
        _tipoMeta,
        tipo.isAcceptableOrUnknown(data['tipo']!, _tipoMeta),
      );
    } else if (isInserting) {
      context.missing(_tipoMeta);
    }
    if (data.containsKey('minutos')) {
      context.handle(
        _minutosMeta,
        minutos.isAcceptableOrUnknown(data['minutos']!, _minutosMeta),
      );
    } else if (isInserting) {
      context.missing(_minutosMeta);
    }
    if (data.containsKey('app')) {
      context.handle(
        _appMeta,
        app.isAcceptableOrUnknown(data['app']!, _appMeta),
      );
    }
    if (data.containsKey('motivo')) {
      context.handle(
        _motivoMeta,
        motivo.isAcceptableOrUnknown(data['motivo']!, _motivoMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  FilaMovimiento map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return FilaMovimiento(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      actualizadoEn: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}actualizado_en'],
      )!,
      borrado: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}borrado'],
      )!,
      fecha: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}fecha'],
      )!,
      tipo: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tipo'],
      )!,
      minutos: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}minutos'],
      )!,
      app: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}app'],
      ),
      motivo: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}motivo'],
      )!,
    );
  }

  @override
  $MovimientosCarteraTable createAlias(String alias) {
    return $MovimientosCarteraTable(attachedDatabase, alias);
  }
}

class FilaMovimiento extends DataClass implements Insertable<FilaMovimiento> {
  final String id;
  final DateTime actualizadoEn;
  final bool borrado;
  final DateTime fecha;

  /// gastado, castigo o extra.
  final String tipo;
  final int minutos;
  final String? app;
  final String motivo;
  const FilaMovimiento({
    required this.id,
    required this.actualizadoEn,
    required this.borrado,
    required this.fecha,
    required this.tipo,
    required this.minutos,
    this.app,
    required this.motivo,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['actualizado_en'] = Variable<DateTime>(actualizadoEn);
    map['borrado'] = Variable<bool>(borrado);
    map['fecha'] = Variable<DateTime>(fecha);
    map['tipo'] = Variable<String>(tipo);
    map['minutos'] = Variable<int>(minutos);
    if (!nullToAbsent || app != null) {
      map['app'] = Variable<String>(app);
    }
    map['motivo'] = Variable<String>(motivo);
    return map;
  }

  MovimientosCarteraCompanion toCompanion(bool nullToAbsent) {
    return MovimientosCarteraCompanion(
      id: Value(id),
      actualizadoEn: Value(actualizadoEn),
      borrado: Value(borrado),
      fecha: Value(fecha),
      tipo: Value(tipo),
      minutos: Value(minutos),
      app: app == null && nullToAbsent ? const Value.absent() : Value(app),
      motivo: Value(motivo),
    );
  }

  factory FilaMovimiento.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return FilaMovimiento(
      id: serializer.fromJson<String>(json['id']),
      actualizadoEn: serializer.fromJson<DateTime>(json['actualizadoEn']),
      borrado: serializer.fromJson<bool>(json['borrado']),
      fecha: serializer.fromJson<DateTime>(json['fecha']),
      tipo: serializer.fromJson<String>(json['tipo']),
      minutos: serializer.fromJson<int>(json['minutos']),
      app: serializer.fromJson<String?>(json['app']),
      motivo: serializer.fromJson<String>(json['motivo']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'actualizadoEn': serializer.toJson<DateTime>(actualizadoEn),
      'borrado': serializer.toJson<bool>(borrado),
      'fecha': serializer.toJson<DateTime>(fecha),
      'tipo': serializer.toJson<String>(tipo),
      'minutos': serializer.toJson<int>(minutos),
      'app': serializer.toJson<String?>(app),
      'motivo': serializer.toJson<String>(motivo),
    };
  }

  FilaMovimiento copyWith({
    String? id,
    DateTime? actualizadoEn,
    bool? borrado,
    DateTime? fecha,
    String? tipo,
    int? minutos,
    Value<String?> app = const Value.absent(),
    String? motivo,
  }) => FilaMovimiento(
    id: id ?? this.id,
    actualizadoEn: actualizadoEn ?? this.actualizadoEn,
    borrado: borrado ?? this.borrado,
    fecha: fecha ?? this.fecha,
    tipo: tipo ?? this.tipo,
    minutos: minutos ?? this.minutos,
    app: app.present ? app.value : this.app,
    motivo: motivo ?? this.motivo,
  );
  FilaMovimiento copyWithCompanion(MovimientosCarteraCompanion data) {
    return FilaMovimiento(
      id: data.id.present ? data.id.value : this.id,
      actualizadoEn: data.actualizadoEn.present
          ? data.actualizadoEn.value
          : this.actualizadoEn,
      borrado: data.borrado.present ? data.borrado.value : this.borrado,
      fecha: data.fecha.present ? data.fecha.value : this.fecha,
      tipo: data.tipo.present ? data.tipo.value : this.tipo,
      minutos: data.minutos.present ? data.minutos.value : this.minutos,
      app: data.app.present ? data.app.value : this.app,
      motivo: data.motivo.present ? data.motivo.value : this.motivo,
    );
  }

  @override
  String toString() {
    return (StringBuffer('FilaMovimiento(')
          ..write('id: $id, ')
          ..write('actualizadoEn: $actualizadoEn, ')
          ..write('borrado: $borrado, ')
          ..write('fecha: $fecha, ')
          ..write('tipo: $tipo, ')
          ..write('minutos: $minutos, ')
          ..write('app: $app, ')
          ..write('motivo: $motivo')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    actualizadoEn,
    borrado,
    fecha,
    tipo,
    minutos,
    app,
    motivo,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is FilaMovimiento &&
          other.id == this.id &&
          other.actualizadoEn == this.actualizadoEn &&
          other.borrado == this.borrado &&
          other.fecha == this.fecha &&
          other.tipo == this.tipo &&
          other.minutos == this.minutos &&
          other.app == this.app &&
          other.motivo == this.motivo);
}

class MovimientosCarteraCompanion extends UpdateCompanion<FilaMovimiento> {
  final Value<String> id;
  final Value<DateTime> actualizadoEn;
  final Value<bool> borrado;
  final Value<DateTime> fecha;
  final Value<String> tipo;
  final Value<int> minutos;
  final Value<String?> app;
  final Value<String> motivo;
  final Value<int> rowid;
  const MovimientosCarteraCompanion({
    this.id = const Value.absent(),
    this.actualizadoEn = const Value.absent(),
    this.borrado = const Value.absent(),
    this.fecha = const Value.absent(),
    this.tipo = const Value.absent(),
    this.minutos = const Value.absent(),
    this.app = const Value.absent(),
    this.motivo = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MovimientosCarteraCompanion.insert({
    required String id,
    this.actualizadoEn = const Value.absent(),
    this.borrado = const Value.absent(),
    required DateTime fecha,
    required String tipo,
    required int minutos,
    this.app = const Value.absent(),
    this.motivo = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       fecha = Value(fecha),
       tipo = Value(tipo),
       minutos = Value(minutos);
  static Insertable<FilaMovimiento> custom({
    Expression<String>? id,
    Expression<DateTime>? actualizadoEn,
    Expression<bool>? borrado,
    Expression<DateTime>? fecha,
    Expression<String>? tipo,
    Expression<int>? minutos,
    Expression<String>? app,
    Expression<String>? motivo,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (actualizadoEn != null) 'actualizado_en': actualizadoEn,
      if (borrado != null) 'borrado': borrado,
      if (fecha != null) 'fecha': fecha,
      if (tipo != null) 'tipo': tipo,
      if (minutos != null) 'minutos': minutos,
      if (app != null) 'app': app,
      if (motivo != null) 'motivo': motivo,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MovimientosCarteraCompanion copyWith({
    Value<String>? id,
    Value<DateTime>? actualizadoEn,
    Value<bool>? borrado,
    Value<DateTime>? fecha,
    Value<String>? tipo,
    Value<int>? minutos,
    Value<String?>? app,
    Value<String>? motivo,
    Value<int>? rowid,
  }) {
    return MovimientosCarteraCompanion(
      id: id ?? this.id,
      actualizadoEn: actualizadoEn ?? this.actualizadoEn,
      borrado: borrado ?? this.borrado,
      fecha: fecha ?? this.fecha,
      tipo: tipo ?? this.tipo,
      minutos: minutos ?? this.minutos,
      app: app ?? this.app,
      motivo: motivo ?? this.motivo,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (actualizadoEn.present) {
      map['actualizado_en'] = Variable<DateTime>(actualizadoEn.value);
    }
    if (borrado.present) {
      map['borrado'] = Variable<bool>(borrado.value);
    }
    if (fecha.present) {
      map['fecha'] = Variable<DateTime>(fecha.value);
    }
    if (tipo.present) {
      map['tipo'] = Variable<String>(tipo.value);
    }
    if (minutos.present) {
      map['minutos'] = Variable<int>(minutos.value);
    }
    if (app.present) {
      map['app'] = Variable<String>(app.value);
    }
    if (motivo.present) {
      map['motivo'] = Variable<String>(motivo.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MovimientosCarteraCompanion(')
          ..write('id: $id, ')
          ..write('actualizadoEn: $actualizadoEn, ')
          ..write('borrado: $borrado, ')
          ..write('fecha: $fecha, ')
          ..write('tipo: $tipo, ')
          ..write('minutos: $minutos, ')
          ..write('app: $app, ')
          ..write('motivo: $motivo, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$BaseDatos extends GeneratedDatabase {
  _$BaseDatos(QueryExecutor e) : super(e);
  $BaseDatosManager get managers => $BaseDatosManager(this);
  late final $AsignaturasTable asignaturas = $AsignaturasTable(this);
  late final $ClasesTable clases = $ClasesTable(this);
  late final $TareasTable tareas = $TareasTable(this);
  late final $DiasSinClaseTable diasSinClase = $DiasSinClaseTable(this);
  late final $CuentasAtrasTable cuentasAtras = $CuentasAtrasTable(this);
  late final $NotasTable notas = $NotasTable(this);
  late final $HabitosTable habitos = $HabitosTable(this);
  late final $RegistrosHabitoTable registrosHabito = $RegistrosHabitoTable(
    this,
  );
  late final $SesionesEstudioTable sesionesEstudio = $SesionesEstudioTable(
    this,
  );
  late final $EntradasDiarioTable entradasDiario = $EntradasDiarioTable(this);
  late final $LibrosTable libros = $LibrosTable(this);
  late final $MetasTable metas = $MetasTable(this);
  late final $TemasTable temas = $TemasTable(this);
  late final $SuenosTable suenos = $SuenosTable(this);
  late final $ActividadesTable actividades = $ActividadesTable(this);
  late final $CarpetasTable carpetas = $CarpetasTable(this);
  late final $ArchivosTable archivos = $ArchivosTable(this);
  late final $AnotacionesTable anotaciones = $AnotacionesTable(this);
  late final $DiarioClaseTable diarioClase = $DiarioClaseTable(this);
  late final $PlanesTable planes = $PlanesTable(this);
  late final $MovimientosCarteraTable movimientosCartera =
      $MovimientosCarteraTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    asignaturas,
    clases,
    tareas,
    diasSinClase,
    cuentasAtras,
    notas,
    habitos,
    registrosHabito,
    sesionesEstudio,
    entradasDiario,
    libros,
    metas,
    temas,
    suenos,
    actividades,
    carpetas,
    archivos,
    anotaciones,
    diarioClase,
    planes,
    movimientosCartera,
  ];
}

typedef $$AsignaturasTableCreateCompanionBuilder =
    AsignaturasCompanion Function({
      required String id,
      Value<DateTime> actualizadoEn,
      Value<bool> borrado,
      required String nombre,
      required String colorId,
      Value<int> orden,
      Value<int> rowid,
    });
typedef $$AsignaturasTableUpdateCompanionBuilder =
    AsignaturasCompanion Function({
      Value<String> id,
      Value<DateTime> actualizadoEn,
      Value<bool> borrado,
      Value<String> nombre,
      Value<String> colorId,
      Value<int> orden,
      Value<int> rowid,
    });

class $$AsignaturasTableFilterComposer
    extends Composer<_$BaseDatos, $AsignaturasTable> {
  $$AsignaturasTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get actualizadoEn => $composableBuilder(
    column: $table.actualizadoEn,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get borrado => $composableBuilder(
    column: $table.borrado,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get nombre => $composableBuilder(
    column: $table.nombre,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get colorId => $composableBuilder(
    column: $table.colorId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get orden => $composableBuilder(
    column: $table.orden,
    builder: (column) => ColumnFilters(column),
  );
}

class $$AsignaturasTableOrderingComposer
    extends Composer<_$BaseDatos, $AsignaturasTable> {
  $$AsignaturasTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get actualizadoEn => $composableBuilder(
    column: $table.actualizadoEn,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get borrado => $composableBuilder(
    column: $table.borrado,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get nombre => $composableBuilder(
    column: $table.nombre,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get colorId => $composableBuilder(
    column: $table.colorId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get orden => $composableBuilder(
    column: $table.orden,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$AsignaturasTableAnnotationComposer
    extends Composer<_$BaseDatos, $AsignaturasTable> {
  $$AsignaturasTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<DateTime> get actualizadoEn => $composableBuilder(
    column: $table.actualizadoEn,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get borrado =>
      $composableBuilder(column: $table.borrado, builder: (column) => column);

  GeneratedColumn<String> get nombre =>
      $composableBuilder(column: $table.nombre, builder: (column) => column);

  GeneratedColumn<String> get colorId =>
      $composableBuilder(column: $table.colorId, builder: (column) => column);

  GeneratedColumn<int> get orden =>
      $composableBuilder(column: $table.orden, builder: (column) => column);
}

class $$AsignaturasTableTableManager
    extends
        RootTableManager<
          _$BaseDatos,
          $AsignaturasTable,
          FilaAsignatura,
          $$AsignaturasTableFilterComposer,
          $$AsignaturasTableOrderingComposer,
          $$AsignaturasTableAnnotationComposer,
          $$AsignaturasTableCreateCompanionBuilder,
          $$AsignaturasTableUpdateCompanionBuilder,
          (
            FilaAsignatura,
            BaseReferences<_$BaseDatos, $AsignaturasTable, FilaAsignatura>,
          ),
          FilaAsignatura,
          PrefetchHooks Function()
        > {
  $$AsignaturasTableTableManager(_$BaseDatos db, $AsignaturasTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AsignaturasTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AsignaturasTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AsignaturasTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<DateTime> actualizadoEn = const Value.absent(),
                Value<bool> borrado = const Value.absent(),
                Value<String> nombre = const Value.absent(),
                Value<String> colorId = const Value.absent(),
                Value<int> orden = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AsignaturasCompanion(
                id: id,
                actualizadoEn: actualizadoEn,
                borrado: borrado,
                nombre: nombre,
                colorId: colorId,
                orden: orden,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<DateTime> actualizadoEn = const Value.absent(),
                Value<bool> borrado = const Value.absent(),
                required String nombre,
                required String colorId,
                Value<int> orden = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AsignaturasCompanion.insert(
                id: id,
                actualizadoEn: actualizadoEn,
                borrado: borrado,
                nombre: nombre,
                colorId: colorId,
                orden: orden,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$AsignaturasTable, FilaAsignatura>(table),
                  BaseReferences<
                    _$BaseDatos,
                    $AsignaturasTable,
                    FilaAsignatura
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$AsignaturasTableProcessedTableManager =
    ProcessedTableManager<
      _$BaseDatos,
      $AsignaturasTable,
      FilaAsignatura,
      $$AsignaturasTableFilterComposer,
      $$AsignaturasTableOrderingComposer,
      $$AsignaturasTableAnnotationComposer,
      $$AsignaturasTableCreateCompanionBuilder,
      $$AsignaturasTableUpdateCompanionBuilder,
      (
        FilaAsignatura,
        BaseReferences<_$BaseDatos, $AsignaturasTable, FilaAsignatura>,
      ),
      FilaAsignatura,
      PrefetchHooks Function()
    >;
typedef $$ClasesTableCreateCompanionBuilder = ClasesCompanion Function({
  required String id,
  Value<DateTime> actualizadoEn,
  Value<bool> borrado,
  required String asignaturaId,
  required int diaSemana,
  required int franja,
  Value<String?> aula,
  Value<int> rowid,
});
typedef $$ClasesTableUpdateCompanionBuilder = ClasesCompanion Function({
  Value<String> id,
  Value<DateTime> actualizadoEn,
  Value<bool> borrado,
  Value<String> asignaturaId,
  Value<int> diaSemana,
  Value<int> franja,
  Value<String?> aula,
  Value<int> rowid,
});

class $$ClasesTableFilterComposer extends Composer<_$BaseDatos, $ClasesTable> {
  $$ClasesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get actualizadoEn => $composableBuilder(
    column: $table.actualizadoEn,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get borrado => $composableBuilder(
    column: $table.borrado,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get asignaturaId => $composableBuilder(
    column: $table.asignaturaId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get diaSemana => $composableBuilder(
    column: $table.diaSemana,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get franja => $composableBuilder(
    column: $table.franja,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get aula => $composableBuilder(
    column: $table.aula,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ClasesTableOrderingComposer
    extends Composer<_$BaseDatos, $ClasesTable> {
  $$ClasesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get actualizadoEn => $composableBuilder(
    column: $table.actualizadoEn,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get borrado => $composableBuilder(
    column: $table.borrado,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get asignaturaId => $composableBuilder(
    column: $table.asignaturaId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get diaSemana => $composableBuilder(
    column: $table.diaSemana,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get franja => $composableBuilder(
    column: $table.franja,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get aula => $composableBuilder(
    column: $table.aula,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ClasesTableAnnotationComposer
    extends Composer<_$BaseDatos, $ClasesTable> {
  $$ClasesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<DateTime> get actualizadoEn => $composableBuilder(
    column: $table.actualizadoEn,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get borrado =>
      $composableBuilder(column: $table.borrado, builder: (column) => column);

  GeneratedColumn<String> get asignaturaId => $composableBuilder(
    column: $table.asignaturaId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get diaSemana =>
      $composableBuilder(column: $table.diaSemana, builder: (column) => column);

  GeneratedColumn<int> get franja =>
      $composableBuilder(column: $table.franja, builder: (column) => column);

  GeneratedColumn<String> get aula =>
      $composableBuilder(column: $table.aula, builder: (column) => column);
}

class $$ClasesTableTableManager
    extends
        RootTableManager<
          _$BaseDatos,
          $ClasesTable,
          FilaClase,
          $$ClasesTableFilterComposer,
          $$ClasesTableOrderingComposer,
          $$ClasesTableAnnotationComposer,
          $$ClasesTableCreateCompanionBuilder,
          $$ClasesTableUpdateCompanionBuilder,
          (FilaClase, BaseReferences<_$BaseDatos, $ClasesTable, FilaClase>),
          FilaClase,
          PrefetchHooks Function()
        > {
  $$ClasesTableTableManager(_$BaseDatos db, $ClasesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ClasesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ClasesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ClasesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<DateTime> actualizadoEn = const Value.absent(),
                Value<bool> borrado = const Value.absent(),
                Value<String> asignaturaId = const Value.absent(),
                Value<int> diaSemana = const Value.absent(),
                Value<int> franja = const Value.absent(),
                Value<String?> aula = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ClasesCompanion(
                id: id,
                actualizadoEn: actualizadoEn,
                borrado: borrado,
                asignaturaId: asignaturaId,
                diaSemana: diaSemana,
                franja: franja,
                aula: aula,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<DateTime> actualizadoEn = const Value.absent(),
                Value<bool> borrado = const Value.absent(),
                required String asignaturaId,
                required int diaSemana,
                required int franja,
                Value<String?> aula = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ClasesCompanion.insert(
                id: id,
                actualizadoEn: actualizadoEn,
                borrado: borrado,
                asignaturaId: asignaturaId,
                diaSemana: diaSemana,
                franja: franja,
                aula: aula,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ClasesTable, FilaClase>(table),
                  BaseReferences<_$BaseDatos, $ClasesTable, FilaClase>(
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

typedef $$ClasesTableProcessedTableManager =
    ProcessedTableManager<
      _$BaseDatos,
      $ClasesTable,
      FilaClase,
      $$ClasesTableFilterComposer,
      $$ClasesTableOrderingComposer,
      $$ClasesTableAnnotationComposer,
      $$ClasesTableCreateCompanionBuilder,
      $$ClasesTableUpdateCompanionBuilder,
      (FilaClase, BaseReferences<_$BaseDatos, $ClasesTable, FilaClase>),
      FilaClase,
      PrefetchHooks Function()
    >;
typedef $$TareasTableCreateCompanionBuilder = TareasCompanion Function({
  required String id,
  Value<DateTime> actualizadoEn,
  Value<bool> borrado,
  Value<String?> asignaturaId,
  required String tipo,
  required String titulo,
  Value<String?> detalle,
  Value<DateTime?> fecha,
  Value<bool> hecha,
  Value<String> origen,
  Value<DateTime> creadoEn,
  Value<String> pasos,
  Value<int?> sensacion,
  Value<double?> notaEsperada,
  Value<double?> notaReal,
  Value<int> rowid,
});
typedef $$TareasTableUpdateCompanionBuilder = TareasCompanion Function({
  Value<String> id,
  Value<DateTime> actualizadoEn,
  Value<bool> borrado,
  Value<String?> asignaturaId,
  Value<String> tipo,
  Value<String> titulo,
  Value<String?> detalle,
  Value<DateTime?> fecha,
  Value<bool> hecha,
  Value<String> origen,
  Value<DateTime> creadoEn,
  Value<String> pasos,
  Value<int?> sensacion,
  Value<double?> notaEsperada,
  Value<double?> notaReal,
  Value<int> rowid,
});

class $$TareasTableFilterComposer extends Composer<_$BaseDatos, $TareasTable> {
  $$TareasTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get actualizadoEn => $composableBuilder(
    column: $table.actualizadoEn,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get borrado => $composableBuilder(
    column: $table.borrado,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get asignaturaId => $composableBuilder(
    column: $table.asignaturaId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get tipo => $composableBuilder(
    column: $table.tipo,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get titulo => $composableBuilder(
    column: $table.titulo,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get detalle => $composableBuilder(
    column: $table.detalle,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get fecha => $composableBuilder(
    column: $table.fecha,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get hecha => $composableBuilder(
    column: $table.hecha,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get origen => $composableBuilder(
    column: $table.origen,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get creadoEn => $composableBuilder(
    column: $table.creadoEn,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get pasos => $composableBuilder(
    column: $table.pasos,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sensacion => $composableBuilder(
    column: $table.sensacion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get notaEsperada => $composableBuilder(
    column: $table.notaEsperada,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get notaReal => $composableBuilder(
    column: $table.notaReal,
    builder: (column) => ColumnFilters(column),
  );
}

class $$TareasTableOrderingComposer
    extends Composer<_$BaseDatos, $TareasTable> {
  $$TareasTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get actualizadoEn => $composableBuilder(
    column: $table.actualizadoEn,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get borrado => $composableBuilder(
    column: $table.borrado,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get asignaturaId => $composableBuilder(
    column: $table.asignaturaId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tipo => $composableBuilder(
    column: $table.tipo,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get titulo => $composableBuilder(
    column: $table.titulo,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get detalle => $composableBuilder(
    column: $table.detalle,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get fecha => $composableBuilder(
    column: $table.fecha,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get hecha => $composableBuilder(
    column: $table.hecha,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get origen => $composableBuilder(
    column: $table.origen,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get creadoEn => $composableBuilder(
    column: $table.creadoEn,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get pasos => $composableBuilder(
    column: $table.pasos,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sensacion => $composableBuilder(
    column: $table.sensacion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get notaEsperada => $composableBuilder(
    column: $table.notaEsperada,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get notaReal => $composableBuilder(
    column: $table.notaReal,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$TareasTableAnnotationComposer
    extends Composer<_$BaseDatos, $TareasTable> {
  $$TareasTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<DateTime> get actualizadoEn => $composableBuilder(
    column: $table.actualizadoEn,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get borrado =>
      $composableBuilder(column: $table.borrado, builder: (column) => column);

  GeneratedColumn<String> get asignaturaId => $composableBuilder(
    column: $table.asignaturaId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get tipo =>
      $composableBuilder(column: $table.tipo, builder: (column) => column);

  GeneratedColumn<String> get titulo =>
      $composableBuilder(column: $table.titulo, builder: (column) => column);

  GeneratedColumn<String> get detalle =>
      $composableBuilder(column: $table.detalle, builder: (column) => column);

  GeneratedColumn<DateTime> get fecha =>
      $composableBuilder(column: $table.fecha, builder: (column) => column);

  GeneratedColumn<bool> get hecha =>
      $composableBuilder(column: $table.hecha, builder: (column) => column);

  GeneratedColumn<String> get origen =>
      $composableBuilder(column: $table.origen, builder: (column) => column);

  GeneratedColumn<DateTime> get creadoEn =>
      $composableBuilder(column: $table.creadoEn, builder: (column) => column);

  GeneratedColumn<String> get pasos =>
      $composableBuilder(column: $table.pasos, builder: (column) => column);

  GeneratedColumn<int> get sensacion =>
      $composableBuilder(column: $table.sensacion, builder: (column) => column);

  GeneratedColumn<double> get notaEsperada => $composableBuilder(
    column: $table.notaEsperada,
    builder: (column) => column,
  );

  GeneratedColumn<double> get notaReal =>
      $composableBuilder(column: $table.notaReal, builder: (column) => column);
}

class $$TareasTableTableManager
    extends
        RootTableManager<
          _$BaseDatos,
          $TareasTable,
          FilaTarea,
          $$TareasTableFilterComposer,
          $$TareasTableOrderingComposer,
          $$TareasTableAnnotationComposer,
          $$TareasTableCreateCompanionBuilder,
          $$TareasTableUpdateCompanionBuilder,
          (FilaTarea, BaseReferences<_$BaseDatos, $TareasTable, FilaTarea>),
          FilaTarea,
          PrefetchHooks Function()
        > {
  $$TareasTableTableManager(_$BaseDatos db, $TareasTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TareasTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TareasTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$TareasTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<DateTime> actualizadoEn = const Value.absent(),
                Value<bool> borrado = const Value.absent(),
                Value<String?> asignaturaId = const Value.absent(),
                Value<String> tipo = const Value.absent(),
                Value<String> titulo = const Value.absent(),
                Value<String?> detalle = const Value.absent(),
                Value<DateTime?> fecha = const Value.absent(),
                Value<bool> hecha = const Value.absent(),
                Value<String> origen = const Value.absent(),
                Value<DateTime> creadoEn = const Value.absent(),
                Value<String> pasos = const Value.absent(),
                Value<int?> sensacion = const Value.absent(),
                Value<double?> notaEsperada = const Value.absent(),
                Value<double?> notaReal = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TareasCompanion(
                id: id,
                actualizadoEn: actualizadoEn,
                borrado: borrado,
                asignaturaId: asignaturaId,
                tipo: tipo,
                titulo: titulo,
                detalle: detalle,
                fecha: fecha,
                hecha: hecha,
                origen: origen,
                creadoEn: creadoEn,
                pasos: pasos,
                sensacion: sensacion,
                notaEsperada: notaEsperada,
                notaReal: notaReal,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<DateTime> actualizadoEn = const Value.absent(),
                Value<bool> borrado = const Value.absent(),
                Value<String?> asignaturaId = const Value.absent(),
                required String tipo,
                required String titulo,
                Value<String?> detalle = const Value.absent(),
                Value<DateTime?> fecha = const Value.absent(),
                Value<bool> hecha = const Value.absent(),
                Value<String> origen = const Value.absent(),
                Value<DateTime> creadoEn = const Value.absent(),
                Value<String> pasos = const Value.absent(),
                Value<int?> sensacion = const Value.absent(),
                Value<double?> notaEsperada = const Value.absent(),
                Value<double?> notaReal = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TareasCompanion.insert(
                id: id,
                actualizadoEn: actualizadoEn,
                borrado: borrado,
                asignaturaId: asignaturaId,
                tipo: tipo,
                titulo: titulo,
                detalle: detalle,
                fecha: fecha,
                hecha: hecha,
                origen: origen,
                creadoEn: creadoEn,
                pasos: pasos,
                sensacion: sensacion,
                notaEsperada: notaEsperada,
                notaReal: notaReal,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$TareasTable, FilaTarea>(table),
                  BaseReferences<_$BaseDatos, $TareasTable, FilaTarea>(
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

typedef $$TareasTableProcessedTableManager =
    ProcessedTableManager<
      _$BaseDatos,
      $TareasTable,
      FilaTarea,
      $$TareasTableFilterComposer,
      $$TareasTableOrderingComposer,
      $$TareasTableAnnotationComposer,
      $$TareasTableCreateCompanionBuilder,
      $$TareasTableUpdateCompanionBuilder,
      (FilaTarea, BaseReferences<_$BaseDatos, $TareasTable, FilaTarea>),
      FilaTarea,
      PrefetchHooks Function()
    >;
typedef $$DiasSinClaseTableCreateCompanionBuilder =
    DiasSinClaseCompanion Function({
      required String id,
      Value<DateTime> actualizadoEn,
      Value<bool> borrado,
      required DateTime fecha,
      Value<String?> motivo,
      Value<int> rowid,
    });
typedef $$DiasSinClaseTableUpdateCompanionBuilder =
    DiasSinClaseCompanion Function({
      Value<String> id,
      Value<DateTime> actualizadoEn,
      Value<bool> borrado,
      Value<DateTime> fecha,
      Value<String?> motivo,
      Value<int> rowid,
    });

class $$DiasSinClaseTableFilterComposer
    extends Composer<_$BaseDatos, $DiasSinClaseTable> {
  $$DiasSinClaseTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get actualizadoEn => $composableBuilder(
    column: $table.actualizadoEn,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get borrado => $composableBuilder(
    column: $table.borrado,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get fecha => $composableBuilder(
    column: $table.fecha,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get motivo => $composableBuilder(
    column: $table.motivo,
    builder: (column) => ColumnFilters(column),
  );
}

class $$DiasSinClaseTableOrderingComposer
    extends Composer<_$BaseDatos, $DiasSinClaseTable> {
  $$DiasSinClaseTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get actualizadoEn => $composableBuilder(
    column: $table.actualizadoEn,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get borrado => $composableBuilder(
    column: $table.borrado,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get fecha => $composableBuilder(
    column: $table.fecha,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get motivo => $composableBuilder(
    column: $table.motivo,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$DiasSinClaseTableAnnotationComposer
    extends Composer<_$BaseDatos, $DiasSinClaseTable> {
  $$DiasSinClaseTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<DateTime> get actualizadoEn => $composableBuilder(
    column: $table.actualizadoEn,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get borrado =>
      $composableBuilder(column: $table.borrado, builder: (column) => column);

  GeneratedColumn<DateTime> get fecha =>
      $composableBuilder(column: $table.fecha, builder: (column) => column);

  GeneratedColumn<String> get motivo =>
      $composableBuilder(column: $table.motivo, builder: (column) => column);
}

class $$DiasSinClaseTableTableManager
    extends
        RootTableManager<
          _$BaseDatos,
          $DiasSinClaseTable,
          FilaDiaSinClase,
          $$DiasSinClaseTableFilterComposer,
          $$DiasSinClaseTableOrderingComposer,
          $$DiasSinClaseTableAnnotationComposer,
          $$DiasSinClaseTableCreateCompanionBuilder,
          $$DiasSinClaseTableUpdateCompanionBuilder,
          (
            FilaDiaSinClase,
            BaseReferences<_$BaseDatos, $DiasSinClaseTable, FilaDiaSinClase>,
          ),
          FilaDiaSinClase,
          PrefetchHooks Function()
        > {
  $$DiasSinClaseTableTableManager(_$BaseDatos db, $DiasSinClaseTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DiasSinClaseTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DiasSinClaseTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DiasSinClaseTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<DateTime> actualizadoEn = const Value.absent(),
                Value<bool> borrado = const Value.absent(),
                Value<DateTime> fecha = const Value.absent(),
                Value<String?> motivo = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DiasSinClaseCompanion(
                id: id,
                actualizadoEn: actualizadoEn,
                borrado: borrado,
                fecha: fecha,
                motivo: motivo,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<DateTime> actualizadoEn = const Value.absent(),
                Value<bool> borrado = const Value.absent(),
                required DateTime fecha,
                Value<String?> motivo = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DiasSinClaseCompanion.insert(
                id: id,
                actualizadoEn: actualizadoEn,
                borrado: borrado,
                fecha: fecha,
                motivo: motivo,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$DiasSinClaseTable, FilaDiaSinClase>(table),
                  BaseReferences<
                    _$BaseDatos,
                    $DiasSinClaseTable,
                    FilaDiaSinClase
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$DiasSinClaseTableProcessedTableManager =
    ProcessedTableManager<
      _$BaseDatos,
      $DiasSinClaseTable,
      FilaDiaSinClase,
      $$DiasSinClaseTableFilterComposer,
      $$DiasSinClaseTableOrderingComposer,
      $$DiasSinClaseTableAnnotationComposer,
      $$DiasSinClaseTableCreateCompanionBuilder,
      $$DiasSinClaseTableUpdateCompanionBuilder,
      (
        FilaDiaSinClase,
        BaseReferences<_$BaseDatos, $DiasSinClaseTable, FilaDiaSinClase>,
      ),
      FilaDiaSinClase,
      PrefetchHooks Function()
    >;
typedef $$CuentasAtrasTableCreateCompanionBuilder =
    CuentasAtrasCompanion Function({
      required String id,
      Value<DateTime> actualizadoEn,
      Value<bool> borrado,
      required String nombre,
      required DateTime fecha,
      Value<int> rowid,
    });
typedef $$CuentasAtrasTableUpdateCompanionBuilder =
    CuentasAtrasCompanion Function({
      Value<String> id,
      Value<DateTime> actualizadoEn,
      Value<bool> borrado,
      Value<String> nombre,
      Value<DateTime> fecha,
      Value<int> rowid,
    });

class $$CuentasAtrasTableFilterComposer
    extends Composer<_$BaseDatos, $CuentasAtrasTable> {
  $$CuentasAtrasTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get actualizadoEn => $composableBuilder(
    column: $table.actualizadoEn,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get borrado => $composableBuilder(
    column: $table.borrado,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get nombre => $composableBuilder(
    column: $table.nombre,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get fecha => $composableBuilder(
    column: $table.fecha,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CuentasAtrasTableOrderingComposer
    extends Composer<_$BaseDatos, $CuentasAtrasTable> {
  $$CuentasAtrasTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get actualizadoEn => $composableBuilder(
    column: $table.actualizadoEn,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get borrado => $composableBuilder(
    column: $table.borrado,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get nombre => $composableBuilder(
    column: $table.nombre,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get fecha => $composableBuilder(
    column: $table.fecha,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CuentasAtrasTableAnnotationComposer
    extends Composer<_$BaseDatos, $CuentasAtrasTable> {
  $$CuentasAtrasTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<DateTime> get actualizadoEn => $composableBuilder(
    column: $table.actualizadoEn,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get borrado =>
      $composableBuilder(column: $table.borrado, builder: (column) => column);

  GeneratedColumn<String> get nombre =>
      $composableBuilder(column: $table.nombre, builder: (column) => column);

  GeneratedColumn<DateTime> get fecha =>
      $composableBuilder(column: $table.fecha, builder: (column) => column);
}

class $$CuentasAtrasTableTableManager
    extends
        RootTableManager<
          _$BaseDatos,
          $CuentasAtrasTable,
          FilaCuentaAtras,
          $$CuentasAtrasTableFilterComposer,
          $$CuentasAtrasTableOrderingComposer,
          $$CuentasAtrasTableAnnotationComposer,
          $$CuentasAtrasTableCreateCompanionBuilder,
          $$CuentasAtrasTableUpdateCompanionBuilder,
          (
            FilaCuentaAtras,
            BaseReferences<_$BaseDatos, $CuentasAtrasTable, FilaCuentaAtras>,
          ),
          FilaCuentaAtras,
          PrefetchHooks Function()
        > {
  $$CuentasAtrasTableTableManager(_$BaseDatos db, $CuentasAtrasTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CuentasAtrasTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CuentasAtrasTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CuentasAtrasTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<DateTime> actualizadoEn = const Value.absent(),
                Value<bool> borrado = const Value.absent(),
                Value<String> nombre = const Value.absent(),
                Value<DateTime> fecha = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CuentasAtrasCompanion(
                id: id,
                actualizadoEn: actualizadoEn,
                borrado: borrado,
                nombre: nombre,
                fecha: fecha,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<DateTime> actualizadoEn = const Value.absent(),
                Value<bool> borrado = const Value.absent(),
                required String nombre,
                required DateTime fecha,
                Value<int> rowid = const Value.absent(),
              }) => CuentasAtrasCompanion.insert(
                id: id,
                actualizadoEn: actualizadoEn,
                borrado: borrado,
                nombre: nombre,
                fecha: fecha,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CuentasAtrasTable, FilaCuentaAtras>(table),
                  BaseReferences<
                    _$BaseDatos,
                    $CuentasAtrasTable,
                    FilaCuentaAtras
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CuentasAtrasTableProcessedTableManager =
    ProcessedTableManager<
      _$BaseDatos,
      $CuentasAtrasTable,
      FilaCuentaAtras,
      $$CuentasAtrasTableFilterComposer,
      $$CuentasAtrasTableOrderingComposer,
      $$CuentasAtrasTableAnnotationComposer,
      $$CuentasAtrasTableCreateCompanionBuilder,
      $$CuentasAtrasTableUpdateCompanionBuilder,
      (
        FilaCuentaAtras,
        BaseReferences<_$BaseDatos, $CuentasAtrasTable, FilaCuentaAtras>,
      ),
      FilaCuentaAtras,
      PrefetchHooks Function()
    >;
typedef $$NotasTableCreateCompanionBuilder = NotasCompanion Function({
  required String id,
  Value<DateTime> actualizadoEn,
  Value<bool> borrado,
  required String asignaturaId,
  required String descripcion,
  required double valor,
  required double peso,
  required int evaluacion,
  Value<DateTime?> fecha,
  Value<int> rowid,
});
typedef $$NotasTableUpdateCompanionBuilder = NotasCompanion Function({
  Value<String> id,
  Value<DateTime> actualizadoEn,
  Value<bool> borrado,
  Value<String> asignaturaId,
  Value<String> descripcion,
  Value<double> valor,
  Value<double> peso,
  Value<int> evaluacion,
  Value<DateTime?> fecha,
  Value<int> rowid,
});

class $$NotasTableFilterComposer extends Composer<_$BaseDatos, $NotasTable> {
  $$NotasTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get actualizadoEn => $composableBuilder(
    column: $table.actualizadoEn,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get borrado => $composableBuilder(
    column: $table.borrado,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get asignaturaId => $composableBuilder(
    column: $table.asignaturaId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get descripcion => $composableBuilder(
    column: $table.descripcion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get valor => $composableBuilder(
    column: $table.valor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get peso => $composableBuilder(
    column: $table.peso,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get evaluacion => $composableBuilder(
    column: $table.evaluacion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get fecha => $composableBuilder(
    column: $table.fecha,
    builder: (column) => ColumnFilters(column),
  );
}

class $$NotasTableOrderingComposer extends Composer<_$BaseDatos, $NotasTable> {
  $$NotasTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get actualizadoEn => $composableBuilder(
    column: $table.actualizadoEn,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get borrado => $composableBuilder(
    column: $table.borrado,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get asignaturaId => $composableBuilder(
    column: $table.asignaturaId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get descripcion => $composableBuilder(
    column: $table.descripcion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get valor => $composableBuilder(
    column: $table.valor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get peso => $composableBuilder(
    column: $table.peso,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get evaluacion => $composableBuilder(
    column: $table.evaluacion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get fecha => $composableBuilder(
    column: $table.fecha,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$NotasTableAnnotationComposer
    extends Composer<_$BaseDatos, $NotasTable> {
  $$NotasTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<DateTime> get actualizadoEn => $composableBuilder(
    column: $table.actualizadoEn,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get borrado =>
      $composableBuilder(column: $table.borrado, builder: (column) => column);

  GeneratedColumn<String> get asignaturaId => $composableBuilder(
    column: $table.asignaturaId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get descripcion => $composableBuilder(
    column: $table.descripcion,
    builder: (column) => column,
  );

  GeneratedColumn<double> get valor =>
      $composableBuilder(column: $table.valor, builder: (column) => column);

  GeneratedColumn<double> get peso =>
      $composableBuilder(column: $table.peso, builder: (column) => column);

  GeneratedColumn<int> get evaluacion => $composableBuilder(
    column: $table.evaluacion,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get fecha =>
      $composableBuilder(column: $table.fecha, builder: (column) => column);
}

class $$NotasTableTableManager
    extends
        RootTableManager<
          _$BaseDatos,
          $NotasTable,
          FilaNota,
          $$NotasTableFilterComposer,
          $$NotasTableOrderingComposer,
          $$NotasTableAnnotationComposer,
          $$NotasTableCreateCompanionBuilder,
          $$NotasTableUpdateCompanionBuilder,
          (FilaNota, BaseReferences<_$BaseDatos, $NotasTable, FilaNota>),
          FilaNota,
          PrefetchHooks Function()
        > {
  $$NotasTableTableManager(_$BaseDatos db, $NotasTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$NotasTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$NotasTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$NotasTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<DateTime> actualizadoEn = const Value.absent(),
                Value<bool> borrado = const Value.absent(),
                Value<String> asignaturaId = const Value.absent(),
                Value<String> descripcion = const Value.absent(),
                Value<double> valor = const Value.absent(),
                Value<double> peso = const Value.absent(),
                Value<int> evaluacion = const Value.absent(),
                Value<DateTime?> fecha = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => NotasCompanion(
                id: id,
                actualizadoEn: actualizadoEn,
                borrado: borrado,
                asignaturaId: asignaturaId,
                descripcion: descripcion,
                valor: valor,
                peso: peso,
                evaluacion: evaluacion,
                fecha: fecha,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<DateTime> actualizadoEn = const Value.absent(),
                Value<bool> borrado = const Value.absent(),
                required String asignaturaId,
                required String descripcion,
                required double valor,
                required double peso,
                required int evaluacion,
                Value<DateTime?> fecha = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => NotasCompanion.insert(
                id: id,
                actualizadoEn: actualizadoEn,
                borrado: borrado,
                asignaturaId: asignaturaId,
                descripcion: descripcion,
                valor: valor,
                peso: peso,
                evaluacion: evaluacion,
                fecha: fecha,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$NotasTable, FilaNota>(table),
                  BaseReferences<_$BaseDatos, $NotasTable, FilaNota>(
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

typedef $$NotasTableProcessedTableManager =
    ProcessedTableManager<
      _$BaseDatos,
      $NotasTable,
      FilaNota,
      $$NotasTableFilterComposer,
      $$NotasTableOrderingComposer,
      $$NotasTableAnnotationComposer,
      $$NotasTableCreateCompanionBuilder,
      $$NotasTableUpdateCompanionBuilder,
      (FilaNota, BaseReferences<_$BaseDatos, $NotasTable, FilaNota>),
      FilaNota,
      PrefetchHooks Function()
    >;
typedef $$HabitosTableCreateCompanionBuilder = HabitosCompanion Function({
  required String id,
  Value<DateTime> actualizadoEn,
  Value<bool> borrado,
  required String nombre,
  required String icono,
  required String dias,
  Value<int?> hora,
  Value<bool> aviso,
  Value<int> orden,
  Value<int> rowid,
});
typedef $$HabitosTableUpdateCompanionBuilder = HabitosCompanion Function({
  Value<String> id,
  Value<DateTime> actualizadoEn,
  Value<bool> borrado,
  Value<String> nombre,
  Value<String> icono,
  Value<String> dias,
  Value<int?> hora,
  Value<bool> aviso,
  Value<int> orden,
  Value<int> rowid,
});

class $$HabitosTableFilterComposer
    extends Composer<_$BaseDatos, $HabitosTable> {
  $$HabitosTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get actualizadoEn => $composableBuilder(
    column: $table.actualizadoEn,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get borrado => $composableBuilder(
    column: $table.borrado,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get nombre => $composableBuilder(
    column: $table.nombre,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get icono => $composableBuilder(
    column: $table.icono,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get dias => $composableBuilder(
    column: $table.dias,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get hora => $composableBuilder(
    column: $table.hora,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get aviso => $composableBuilder(
    column: $table.aviso,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get orden => $composableBuilder(
    column: $table.orden,
    builder: (column) => ColumnFilters(column),
  );
}

class $$HabitosTableOrderingComposer
    extends Composer<_$BaseDatos, $HabitosTable> {
  $$HabitosTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get actualizadoEn => $composableBuilder(
    column: $table.actualizadoEn,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get borrado => $composableBuilder(
    column: $table.borrado,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get nombre => $composableBuilder(
    column: $table.nombre,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get icono => $composableBuilder(
    column: $table.icono,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get dias => $composableBuilder(
    column: $table.dias,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get hora => $composableBuilder(
    column: $table.hora,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get aviso => $composableBuilder(
    column: $table.aviso,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get orden => $composableBuilder(
    column: $table.orden,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$HabitosTableAnnotationComposer
    extends Composer<_$BaseDatos, $HabitosTable> {
  $$HabitosTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<DateTime> get actualizadoEn => $composableBuilder(
    column: $table.actualizadoEn,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get borrado =>
      $composableBuilder(column: $table.borrado, builder: (column) => column);

  GeneratedColumn<String> get nombre =>
      $composableBuilder(column: $table.nombre, builder: (column) => column);

  GeneratedColumn<String> get icono =>
      $composableBuilder(column: $table.icono, builder: (column) => column);

  GeneratedColumn<String> get dias =>
      $composableBuilder(column: $table.dias, builder: (column) => column);

  GeneratedColumn<int> get hora =>
      $composableBuilder(column: $table.hora, builder: (column) => column);

  GeneratedColumn<bool> get aviso =>
      $composableBuilder(column: $table.aviso, builder: (column) => column);

  GeneratedColumn<int> get orden =>
      $composableBuilder(column: $table.orden, builder: (column) => column);
}

class $$HabitosTableTableManager
    extends
        RootTableManager<
          _$BaseDatos,
          $HabitosTable,
          FilaHabito,
          $$HabitosTableFilterComposer,
          $$HabitosTableOrderingComposer,
          $$HabitosTableAnnotationComposer,
          $$HabitosTableCreateCompanionBuilder,
          $$HabitosTableUpdateCompanionBuilder,
          (FilaHabito, BaseReferences<_$BaseDatos, $HabitosTable, FilaHabito>),
          FilaHabito,
          PrefetchHooks Function()
        > {
  $$HabitosTableTableManager(_$BaseDatos db, $HabitosTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$HabitosTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$HabitosTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$HabitosTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<DateTime> actualizadoEn = const Value.absent(),
                Value<bool> borrado = const Value.absent(),
                Value<String> nombre = const Value.absent(),
                Value<String> icono = const Value.absent(),
                Value<String> dias = const Value.absent(),
                Value<int?> hora = const Value.absent(),
                Value<bool> aviso = const Value.absent(),
                Value<int> orden = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => HabitosCompanion(
                id: id,
                actualizadoEn: actualizadoEn,
                borrado: borrado,
                nombre: nombre,
                icono: icono,
                dias: dias,
                hora: hora,
                aviso: aviso,
                orden: orden,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<DateTime> actualizadoEn = const Value.absent(),
                Value<bool> borrado = const Value.absent(),
                required String nombre,
                required String icono,
                required String dias,
                Value<int?> hora = const Value.absent(),
                Value<bool> aviso = const Value.absent(),
                Value<int> orden = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => HabitosCompanion.insert(
                id: id,
                actualizadoEn: actualizadoEn,
                borrado: borrado,
                nombre: nombre,
                icono: icono,
                dias: dias,
                hora: hora,
                aviso: aviso,
                orden: orden,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$HabitosTable, FilaHabito>(table),
                  BaseReferences<_$BaseDatos, $HabitosTable, FilaHabito>(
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

typedef $$HabitosTableProcessedTableManager =
    ProcessedTableManager<
      _$BaseDatos,
      $HabitosTable,
      FilaHabito,
      $$HabitosTableFilterComposer,
      $$HabitosTableOrderingComposer,
      $$HabitosTableAnnotationComposer,
      $$HabitosTableCreateCompanionBuilder,
      $$HabitosTableUpdateCompanionBuilder,
      (FilaHabito, BaseReferences<_$BaseDatos, $HabitosTable, FilaHabito>),
      FilaHabito,
      PrefetchHooks Function()
    >;
typedef $$RegistrosHabitoTableCreateCompanionBuilder =
    RegistrosHabitoCompanion Function({
      required String id,
      Value<DateTime> actualizadoEn,
      Value<bool> borrado,
      required String habitoId,
      required DateTime fecha,
      Value<int> rowid,
    });
typedef $$RegistrosHabitoTableUpdateCompanionBuilder =
    RegistrosHabitoCompanion Function({
      Value<String> id,
      Value<DateTime> actualizadoEn,
      Value<bool> borrado,
      Value<String> habitoId,
      Value<DateTime> fecha,
      Value<int> rowid,
    });

class $$RegistrosHabitoTableFilterComposer
    extends Composer<_$BaseDatos, $RegistrosHabitoTable> {
  $$RegistrosHabitoTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get actualizadoEn => $composableBuilder(
    column: $table.actualizadoEn,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get borrado => $composableBuilder(
    column: $table.borrado,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get habitoId => $composableBuilder(
    column: $table.habitoId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get fecha => $composableBuilder(
    column: $table.fecha,
    builder: (column) => ColumnFilters(column),
  );
}

class $$RegistrosHabitoTableOrderingComposer
    extends Composer<_$BaseDatos, $RegistrosHabitoTable> {
  $$RegistrosHabitoTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get actualizadoEn => $composableBuilder(
    column: $table.actualizadoEn,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get borrado => $composableBuilder(
    column: $table.borrado,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get habitoId => $composableBuilder(
    column: $table.habitoId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get fecha => $composableBuilder(
    column: $table.fecha,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$RegistrosHabitoTableAnnotationComposer
    extends Composer<_$BaseDatos, $RegistrosHabitoTable> {
  $$RegistrosHabitoTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<DateTime> get actualizadoEn => $composableBuilder(
    column: $table.actualizadoEn,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get borrado =>
      $composableBuilder(column: $table.borrado, builder: (column) => column);

  GeneratedColumn<String> get habitoId =>
      $composableBuilder(column: $table.habitoId, builder: (column) => column);

  GeneratedColumn<DateTime> get fecha =>
      $composableBuilder(column: $table.fecha, builder: (column) => column);
}

class $$RegistrosHabitoTableTableManager
    extends
        RootTableManager<
          _$BaseDatos,
          $RegistrosHabitoTable,
          FilaRegistroHabito,
          $$RegistrosHabitoTableFilterComposer,
          $$RegistrosHabitoTableOrderingComposer,
          $$RegistrosHabitoTableAnnotationComposer,
          $$RegistrosHabitoTableCreateCompanionBuilder,
          $$RegistrosHabitoTableUpdateCompanionBuilder,
          (
            FilaRegistroHabito,
            BaseReferences<
              _$BaseDatos,
              $RegistrosHabitoTable,
              FilaRegistroHabito
            >,
          ),
          FilaRegistroHabito,
          PrefetchHooks Function()
        > {
  $$RegistrosHabitoTableTableManager(
    _$BaseDatos db,
    $RegistrosHabitoTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$RegistrosHabitoTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$RegistrosHabitoTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$RegistrosHabitoTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<DateTime> actualizadoEn = const Value.absent(),
                Value<bool> borrado = const Value.absent(),
                Value<String> habitoId = const Value.absent(),
                Value<DateTime> fecha = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => RegistrosHabitoCompanion(
                id: id,
                actualizadoEn: actualizadoEn,
                borrado: borrado,
                habitoId: habitoId,
                fecha: fecha,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<DateTime> actualizadoEn = const Value.absent(),
                Value<bool> borrado = const Value.absent(),
                required String habitoId,
                required DateTime fecha,
                Value<int> rowid = const Value.absent(),
              }) => RegistrosHabitoCompanion.insert(
                id: id,
                actualizadoEn: actualizadoEn,
                borrado: borrado,
                habitoId: habitoId,
                fecha: fecha,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$RegistrosHabitoTable, FilaRegistroHabito>(table),
                  BaseReferences<
                    _$BaseDatos,
                    $RegistrosHabitoTable,
                    FilaRegistroHabito
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$RegistrosHabitoTableProcessedTableManager =
    ProcessedTableManager<
      _$BaseDatos,
      $RegistrosHabitoTable,
      FilaRegistroHabito,
      $$RegistrosHabitoTableFilterComposer,
      $$RegistrosHabitoTableOrderingComposer,
      $$RegistrosHabitoTableAnnotationComposer,
      $$RegistrosHabitoTableCreateCompanionBuilder,
      $$RegistrosHabitoTableUpdateCompanionBuilder,
      (
        FilaRegistroHabito,
        BaseReferences<_$BaseDatos, $RegistrosHabitoTable, FilaRegistroHabito>,
      ),
      FilaRegistroHabito,
      PrefetchHooks Function()
    >;
typedef $$SesionesEstudioTableCreateCompanionBuilder =
    SesionesEstudioCompanion Function({
      required String id,
      Value<DateTime> actualizadoEn,
      Value<bool> borrado,
      Value<String?> asignaturaId,
      required DateTime inicio,
      required int minutos,
      Value<int> rowid,
    });
typedef $$SesionesEstudioTableUpdateCompanionBuilder =
    SesionesEstudioCompanion Function({
      Value<String> id,
      Value<DateTime> actualizadoEn,
      Value<bool> borrado,
      Value<String?> asignaturaId,
      Value<DateTime> inicio,
      Value<int> minutos,
      Value<int> rowid,
    });

class $$SesionesEstudioTableFilterComposer
    extends Composer<_$BaseDatos, $SesionesEstudioTable> {
  $$SesionesEstudioTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get actualizadoEn => $composableBuilder(
    column: $table.actualizadoEn,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get borrado => $composableBuilder(
    column: $table.borrado,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get asignaturaId => $composableBuilder(
    column: $table.asignaturaId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get inicio => $composableBuilder(
    column: $table.inicio,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get minutos => $composableBuilder(
    column: $table.minutos,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SesionesEstudioTableOrderingComposer
    extends Composer<_$BaseDatos, $SesionesEstudioTable> {
  $$SesionesEstudioTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get actualizadoEn => $composableBuilder(
    column: $table.actualizadoEn,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get borrado => $composableBuilder(
    column: $table.borrado,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get asignaturaId => $composableBuilder(
    column: $table.asignaturaId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get inicio => $composableBuilder(
    column: $table.inicio,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get minutos => $composableBuilder(
    column: $table.minutos,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SesionesEstudioTableAnnotationComposer
    extends Composer<_$BaseDatos, $SesionesEstudioTable> {
  $$SesionesEstudioTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<DateTime> get actualizadoEn => $composableBuilder(
    column: $table.actualizadoEn,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get borrado =>
      $composableBuilder(column: $table.borrado, builder: (column) => column);

  GeneratedColumn<String> get asignaturaId => $composableBuilder(
    column: $table.asignaturaId,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get inicio =>
      $composableBuilder(column: $table.inicio, builder: (column) => column);

  GeneratedColumn<int> get minutos =>
      $composableBuilder(column: $table.minutos, builder: (column) => column);
}

class $$SesionesEstudioTableTableManager
    extends
        RootTableManager<
          _$BaseDatos,
          $SesionesEstudioTable,
          FilaSesion,
          $$SesionesEstudioTableFilterComposer,
          $$SesionesEstudioTableOrderingComposer,
          $$SesionesEstudioTableAnnotationComposer,
          $$SesionesEstudioTableCreateCompanionBuilder,
          $$SesionesEstudioTableUpdateCompanionBuilder,
          (
            FilaSesion,
            BaseReferences<_$BaseDatos, $SesionesEstudioTable, FilaSesion>,
          ),
          FilaSesion,
          PrefetchHooks Function()
        > {
  $$SesionesEstudioTableTableManager(
    _$BaseDatos db,
    $SesionesEstudioTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SesionesEstudioTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SesionesEstudioTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SesionesEstudioTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<DateTime> actualizadoEn = const Value.absent(),
                Value<bool> borrado = const Value.absent(),
                Value<String?> asignaturaId = const Value.absent(),
                Value<DateTime> inicio = const Value.absent(),
                Value<int> minutos = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SesionesEstudioCompanion(
                id: id,
                actualizadoEn: actualizadoEn,
                borrado: borrado,
                asignaturaId: asignaturaId,
                inicio: inicio,
                minutos: minutos,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<DateTime> actualizadoEn = const Value.absent(),
                Value<bool> borrado = const Value.absent(),
                Value<String?> asignaturaId = const Value.absent(),
                required DateTime inicio,
                required int minutos,
                Value<int> rowid = const Value.absent(),
              }) => SesionesEstudioCompanion.insert(
                id: id,
                actualizadoEn: actualizadoEn,
                borrado: borrado,
                asignaturaId: asignaturaId,
                inicio: inicio,
                minutos: minutos,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SesionesEstudioTable, FilaSesion>(table),
                  BaseReferences<
                    _$BaseDatos,
                    $SesionesEstudioTable,
                    FilaSesion
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SesionesEstudioTableProcessedTableManager =
    ProcessedTableManager<
      _$BaseDatos,
      $SesionesEstudioTable,
      FilaSesion,
      $$SesionesEstudioTableFilterComposer,
      $$SesionesEstudioTableOrderingComposer,
      $$SesionesEstudioTableAnnotationComposer,
      $$SesionesEstudioTableCreateCompanionBuilder,
      $$SesionesEstudioTableUpdateCompanionBuilder,
      (
        FilaSesion,
        BaseReferences<_$BaseDatos, $SesionesEstudioTable, FilaSesion>,
      ),
      FilaSesion,
      PrefetchHooks Function()
    >;
typedef $$EntradasDiarioTableCreateCompanionBuilder =
    EntradasDiarioCompanion Function({
      required String id,
      Value<DateTime> actualizadoEn,
      Value<bool> borrado,
      required DateTime fecha,
      Value<int?> animo,
      required String texto,
      Value<int> rowid,
    });
typedef $$EntradasDiarioTableUpdateCompanionBuilder =
    EntradasDiarioCompanion Function({
      Value<String> id,
      Value<DateTime> actualizadoEn,
      Value<bool> borrado,
      Value<DateTime> fecha,
      Value<int?> animo,
      Value<String> texto,
      Value<int> rowid,
    });

class $$EntradasDiarioTableFilterComposer
    extends Composer<_$BaseDatos, $EntradasDiarioTable> {
  $$EntradasDiarioTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get actualizadoEn => $composableBuilder(
    column: $table.actualizadoEn,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get borrado => $composableBuilder(
    column: $table.borrado,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get fecha => $composableBuilder(
    column: $table.fecha,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get animo => $composableBuilder(
    column: $table.animo,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get texto => $composableBuilder(
    column: $table.texto,
    builder: (column) => ColumnFilters(column),
  );
}

class $$EntradasDiarioTableOrderingComposer
    extends Composer<_$BaseDatos, $EntradasDiarioTable> {
  $$EntradasDiarioTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get actualizadoEn => $composableBuilder(
    column: $table.actualizadoEn,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get borrado => $composableBuilder(
    column: $table.borrado,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get fecha => $composableBuilder(
    column: $table.fecha,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get animo => $composableBuilder(
    column: $table.animo,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get texto => $composableBuilder(
    column: $table.texto,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$EntradasDiarioTableAnnotationComposer
    extends Composer<_$BaseDatos, $EntradasDiarioTable> {
  $$EntradasDiarioTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<DateTime> get actualizadoEn => $composableBuilder(
    column: $table.actualizadoEn,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get borrado =>
      $composableBuilder(column: $table.borrado, builder: (column) => column);

  GeneratedColumn<DateTime> get fecha =>
      $composableBuilder(column: $table.fecha, builder: (column) => column);

  GeneratedColumn<int> get animo =>
      $composableBuilder(column: $table.animo, builder: (column) => column);

  GeneratedColumn<String> get texto =>
      $composableBuilder(column: $table.texto, builder: (column) => column);
}

class $$EntradasDiarioTableTableManager
    extends
        RootTableManager<
          _$BaseDatos,
          $EntradasDiarioTable,
          FilaDiario,
          $$EntradasDiarioTableFilterComposer,
          $$EntradasDiarioTableOrderingComposer,
          $$EntradasDiarioTableAnnotationComposer,
          $$EntradasDiarioTableCreateCompanionBuilder,
          $$EntradasDiarioTableUpdateCompanionBuilder,
          (
            FilaDiario,
            BaseReferences<_$BaseDatos, $EntradasDiarioTable, FilaDiario>,
          ),
          FilaDiario,
          PrefetchHooks Function()
        > {
  $$EntradasDiarioTableTableManager(_$BaseDatos db, $EntradasDiarioTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$EntradasDiarioTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$EntradasDiarioTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$EntradasDiarioTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<DateTime> actualizadoEn = const Value.absent(),
                Value<bool> borrado = const Value.absent(),
                Value<DateTime> fecha = const Value.absent(),
                Value<int?> animo = const Value.absent(),
                Value<String> texto = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => EntradasDiarioCompanion(
                id: id,
                actualizadoEn: actualizadoEn,
                borrado: borrado,
                fecha: fecha,
                animo: animo,
                texto: texto,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<DateTime> actualizadoEn = const Value.absent(),
                Value<bool> borrado = const Value.absent(),
                required DateTime fecha,
                Value<int?> animo = const Value.absent(),
                required String texto,
                Value<int> rowid = const Value.absent(),
              }) => EntradasDiarioCompanion.insert(
                id: id,
                actualizadoEn: actualizadoEn,
                borrado: borrado,
                fecha: fecha,
                animo: animo,
                texto: texto,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$EntradasDiarioTable, FilaDiario>(table),
                  BaseReferences<_$BaseDatos, $EntradasDiarioTable, FilaDiario>(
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

typedef $$EntradasDiarioTableProcessedTableManager =
    ProcessedTableManager<
      _$BaseDatos,
      $EntradasDiarioTable,
      FilaDiario,
      $$EntradasDiarioTableFilterComposer,
      $$EntradasDiarioTableOrderingComposer,
      $$EntradasDiarioTableAnnotationComposer,
      $$EntradasDiarioTableCreateCompanionBuilder,
      $$EntradasDiarioTableUpdateCompanionBuilder,
      (
        FilaDiario,
        BaseReferences<_$BaseDatos, $EntradasDiarioTable, FilaDiario>,
      ),
      FilaDiario,
      PrefetchHooks Function()
    >;
typedef $$LibrosTableCreateCompanionBuilder = LibrosCompanion Function({
  required String id,
  Value<DateTime> actualizadoEn,
  Value<bool> borrado,
  required String titulo,
  Value<String?> autor,
  required String estado,
  Value<int?> paginas,
  Value<int> pagina,
  Value<int?> valoracion,
  Value<String?> notas,
  Value<DateTime?> inicio,
  Value<DateTime?> fin,
  Value<int> rowid,
});
typedef $$LibrosTableUpdateCompanionBuilder = LibrosCompanion Function({
  Value<String> id,
  Value<DateTime> actualizadoEn,
  Value<bool> borrado,
  Value<String> titulo,
  Value<String?> autor,
  Value<String> estado,
  Value<int?> paginas,
  Value<int> pagina,
  Value<int?> valoracion,
  Value<String?> notas,
  Value<DateTime?> inicio,
  Value<DateTime?> fin,
  Value<int> rowid,
});

class $$LibrosTableFilterComposer extends Composer<_$BaseDatos, $LibrosTable> {
  $$LibrosTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get actualizadoEn => $composableBuilder(
    column: $table.actualizadoEn,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get borrado => $composableBuilder(
    column: $table.borrado,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get titulo => $composableBuilder(
    column: $table.titulo,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get autor => $composableBuilder(
    column: $table.autor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get estado => $composableBuilder(
    column: $table.estado,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get paginas => $composableBuilder(
    column: $table.paginas,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get pagina => $composableBuilder(
    column: $table.pagina,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get valoracion => $composableBuilder(
    column: $table.valoracion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get notas => $composableBuilder(
    column: $table.notas,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get inicio => $composableBuilder(
    column: $table.inicio,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get fin => $composableBuilder(
    column: $table.fin,
    builder: (column) => ColumnFilters(column),
  );
}

class $$LibrosTableOrderingComposer
    extends Composer<_$BaseDatos, $LibrosTable> {
  $$LibrosTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get actualizadoEn => $composableBuilder(
    column: $table.actualizadoEn,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get borrado => $composableBuilder(
    column: $table.borrado,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get titulo => $composableBuilder(
    column: $table.titulo,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get autor => $composableBuilder(
    column: $table.autor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get estado => $composableBuilder(
    column: $table.estado,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get paginas => $composableBuilder(
    column: $table.paginas,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get pagina => $composableBuilder(
    column: $table.pagina,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get valoracion => $composableBuilder(
    column: $table.valoracion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get notas => $composableBuilder(
    column: $table.notas,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get inicio => $composableBuilder(
    column: $table.inicio,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get fin => $composableBuilder(
    column: $table.fin,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$LibrosTableAnnotationComposer
    extends Composer<_$BaseDatos, $LibrosTable> {
  $$LibrosTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<DateTime> get actualizadoEn => $composableBuilder(
    column: $table.actualizadoEn,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get borrado =>
      $composableBuilder(column: $table.borrado, builder: (column) => column);

  GeneratedColumn<String> get titulo =>
      $composableBuilder(column: $table.titulo, builder: (column) => column);

  GeneratedColumn<String> get autor =>
      $composableBuilder(column: $table.autor, builder: (column) => column);

  GeneratedColumn<String> get estado =>
      $composableBuilder(column: $table.estado, builder: (column) => column);

  GeneratedColumn<int> get paginas =>
      $composableBuilder(column: $table.paginas, builder: (column) => column);

  GeneratedColumn<int> get pagina =>
      $composableBuilder(column: $table.pagina, builder: (column) => column);

  GeneratedColumn<int> get valoracion => $composableBuilder(
    column: $table.valoracion,
    builder: (column) => column,
  );

  GeneratedColumn<String> get notas =>
      $composableBuilder(column: $table.notas, builder: (column) => column);

  GeneratedColumn<DateTime> get inicio =>
      $composableBuilder(column: $table.inicio, builder: (column) => column);

  GeneratedColumn<DateTime> get fin =>
      $composableBuilder(column: $table.fin, builder: (column) => column);
}

class $$LibrosTableTableManager
    extends
        RootTableManager<
          _$BaseDatos,
          $LibrosTable,
          FilaLibro,
          $$LibrosTableFilterComposer,
          $$LibrosTableOrderingComposer,
          $$LibrosTableAnnotationComposer,
          $$LibrosTableCreateCompanionBuilder,
          $$LibrosTableUpdateCompanionBuilder,
          (FilaLibro, BaseReferences<_$BaseDatos, $LibrosTable, FilaLibro>),
          FilaLibro,
          PrefetchHooks Function()
        > {
  $$LibrosTableTableManager(_$BaseDatos db, $LibrosTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LibrosTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LibrosTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LibrosTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<DateTime> actualizadoEn = const Value.absent(),
                Value<bool> borrado = const Value.absent(),
                Value<String> titulo = const Value.absent(),
                Value<String?> autor = const Value.absent(),
                Value<String> estado = const Value.absent(),
                Value<int?> paginas = const Value.absent(),
                Value<int> pagina = const Value.absent(),
                Value<int?> valoracion = const Value.absent(),
                Value<String?> notas = const Value.absent(),
                Value<DateTime?> inicio = const Value.absent(),
                Value<DateTime?> fin = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LibrosCompanion(
                id: id,
                actualizadoEn: actualizadoEn,
                borrado: borrado,
                titulo: titulo,
                autor: autor,
                estado: estado,
                paginas: paginas,
                pagina: pagina,
                valoracion: valoracion,
                notas: notas,
                inicio: inicio,
                fin: fin,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<DateTime> actualizadoEn = const Value.absent(),
                Value<bool> borrado = const Value.absent(),
                required String titulo,
                Value<String?> autor = const Value.absent(),
                required String estado,
                Value<int?> paginas = const Value.absent(),
                Value<int> pagina = const Value.absent(),
                Value<int?> valoracion = const Value.absent(),
                Value<String?> notas = const Value.absent(),
                Value<DateTime?> inicio = const Value.absent(),
                Value<DateTime?> fin = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LibrosCompanion.insert(
                id: id,
                actualizadoEn: actualizadoEn,
                borrado: borrado,
                titulo: titulo,
                autor: autor,
                estado: estado,
                paginas: paginas,
                pagina: pagina,
                valoracion: valoracion,
                notas: notas,
                inicio: inicio,
                fin: fin,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LibrosTable, FilaLibro>(table),
                  BaseReferences<_$BaseDatos, $LibrosTable, FilaLibro>(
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

typedef $$LibrosTableProcessedTableManager =
    ProcessedTableManager<
      _$BaseDatos,
      $LibrosTable,
      FilaLibro,
      $$LibrosTableFilterComposer,
      $$LibrosTableOrderingComposer,
      $$LibrosTableAnnotationComposer,
      $$LibrosTableCreateCompanionBuilder,
      $$LibrosTableUpdateCompanionBuilder,
      (FilaLibro, BaseReferences<_$BaseDatos, $LibrosTable, FilaLibro>),
      FilaLibro,
      PrefetchHooks Function()
    >;
typedef $$MetasTableCreateCompanionBuilder = MetasCompanion Function({
  required String id,
  Value<DateTime> actualizadoEn,
  Value<bool> borrado,
  required String titulo,
  Value<String?> descripcion,
  Value<DateTime?> fechaLimite,
  Value<bool> conseguida,
  Value<String> pasos,
  Value<DateTime> creadaEn,
  Value<int> rowid,
});
typedef $$MetasTableUpdateCompanionBuilder = MetasCompanion Function({
  Value<String> id,
  Value<DateTime> actualizadoEn,
  Value<bool> borrado,
  Value<String> titulo,
  Value<String?> descripcion,
  Value<DateTime?> fechaLimite,
  Value<bool> conseguida,
  Value<String> pasos,
  Value<DateTime> creadaEn,
  Value<int> rowid,
});

class $$MetasTableFilterComposer extends Composer<_$BaseDatos, $MetasTable> {
  $$MetasTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get actualizadoEn => $composableBuilder(
    column: $table.actualizadoEn,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get borrado => $composableBuilder(
    column: $table.borrado,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get titulo => $composableBuilder(
    column: $table.titulo,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get descripcion => $composableBuilder(
    column: $table.descripcion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get fechaLimite => $composableBuilder(
    column: $table.fechaLimite,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get conseguida => $composableBuilder(
    column: $table.conseguida,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get pasos => $composableBuilder(
    column: $table.pasos,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get creadaEn => $composableBuilder(
    column: $table.creadaEn,
    builder: (column) => ColumnFilters(column),
  );
}

class $$MetasTableOrderingComposer extends Composer<_$BaseDatos, $MetasTable> {
  $$MetasTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get actualizadoEn => $composableBuilder(
    column: $table.actualizadoEn,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get borrado => $composableBuilder(
    column: $table.borrado,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get titulo => $composableBuilder(
    column: $table.titulo,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get descripcion => $composableBuilder(
    column: $table.descripcion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get fechaLimite => $composableBuilder(
    column: $table.fechaLimite,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get conseguida => $composableBuilder(
    column: $table.conseguida,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get pasos => $composableBuilder(
    column: $table.pasos,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get creadaEn => $composableBuilder(
    column: $table.creadaEn,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$MetasTableAnnotationComposer
    extends Composer<_$BaseDatos, $MetasTable> {
  $$MetasTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<DateTime> get actualizadoEn => $composableBuilder(
    column: $table.actualizadoEn,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get borrado =>
      $composableBuilder(column: $table.borrado, builder: (column) => column);

  GeneratedColumn<String> get titulo =>
      $composableBuilder(column: $table.titulo, builder: (column) => column);

  GeneratedColumn<String> get descripcion => $composableBuilder(
    column: $table.descripcion,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get fechaLimite => $composableBuilder(
    column: $table.fechaLimite,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get conseguida => $composableBuilder(
    column: $table.conseguida,
    builder: (column) => column,
  );

  GeneratedColumn<String> get pasos =>
      $composableBuilder(column: $table.pasos, builder: (column) => column);

  GeneratedColumn<DateTime> get creadaEn =>
      $composableBuilder(column: $table.creadaEn, builder: (column) => column);
}

class $$MetasTableTableManager
    extends
        RootTableManager<
          _$BaseDatos,
          $MetasTable,
          FilaMeta,
          $$MetasTableFilterComposer,
          $$MetasTableOrderingComposer,
          $$MetasTableAnnotationComposer,
          $$MetasTableCreateCompanionBuilder,
          $$MetasTableUpdateCompanionBuilder,
          (FilaMeta, BaseReferences<_$BaseDatos, $MetasTable, FilaMeta>),
          FilaMeta,
          PrefetchHooks Function()
        > {
  $$MetasTableTableManager(_$BaseDatos db, $MetasTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MetasTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MetasTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MetasTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<DateTime> actualizadoEn = const Value.absent(),
                Value<bool> borrado = const Value.absent(),
                Value<String> titulo = const Value.absent(),
                Value<String?> descripcion = const Value.absent(),
                Value<DateTime?> fechaLimite = const Value.absent(),
                Value<bool> conseguida = const Value.absent(),
                Value<String> pasos = const Value.absent(),
                Value<DateTime> creadaEn = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MetasCompanion(
                id: id,
                actualizadoEn: actualizadoEn,
                borrado: borrado,
                titulo: titulo,
                descripcion: descripcion,
                fechaLimite: fechaLimite,
                conseguida: conseguida,
                pasos: pasos,
                creadaEn: creadaEn,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<DateTime> actualizadoEn = const Value.absent(),
                Value<bool> borrado = const Value.absent(),
                required String titulo,
                Value<String?> descripcion = const Value.absent(),
                Value<DateTime?> fechaLimite = const Value.absent(),
                Value<bool> conseguida = const Value.absent(),
                Value<String> pasos = const Value.absent(),
                Value<DateTime> creadaEn = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MetasCompanion.insert(
                id: id,
                actualizadoEn: actualizadoEn,
                borrado: borrado,
                titulo: titulo,
                descripcion: descripcion,
                fechaLimite: fechaLimite,
                conseguida: conseguida,
                pasos: pasos,
                creadaEn: creadaEn,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$MetasTable, FilaMeta>(table),
                  BaseReferences<_$BaseDatos, $MetasTable, FilaMeta>(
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

typedef $$MetasTableProcessedTableManager =
    ProcessedTableManager<
      _$BaseDatos,
      $MetasTable,
      FilaMeta,
      $$MetasTableFilterComposer,
      $$MetasTableOrderingComposer,
      $$MetasTableAnnotationComposer,
      $$MetasTableCreateCompanionBuilder,
      $$MetasTableUpdateCompanionBuilder,
      (FilaMeta, BaseReferences<_$BaseDatos, $MetasTable, FilaMeta>),
      FilaMeta,
      PrefetchHooks Function()
    >;
typedef $$TemasTableCreateCompanionBuilder = TemasCompanion Function({
  required String id,
  Value<DateTime> actualizadoEn,
  Value<bool> borrado,
  required String asignaturaId,
  Value<String?> carpetaId,
  required String titulo,
  Value<int> orden,
  Value<String> estado,
  Value<DateTime?> estudiadoEn,
  Value<int> repasosHechos,
  Value<DateTime?> proximoRepaso,
  Value<int> rowid,
});
typedef $$TemasTableUpdateCompanionBuilder = TemasCompanion Function({
  Value<String> id,
  Value<DateTime> actualizadoEn,
  Value<bool> borrado,
  Value<String> asignaturaId,
  Value<String?> carpetaId,
  Value<String> titulo,
  Value<int> orden,
  Value<String> estado,
  Value<DateTime?> estudiadoEn,
  Value<int> repasosHechos,
  Value<DateTime?> proximoRepaso,
  Value<int> rowid,
});

class $$TemasTableFilterComposer extends Composer<_$BaseDatos, $TemasTable> {
  $$TemasTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get actualizadoEn => $composableBuilder(
    column: $table.actualizadoEn,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get borrado => $composableBuilder(
    column: $table.borrado,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get asignaturaId => $composableBuilder(
    column: $table.asignaturaId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get carpetaId => $composableBuilder(
    column: $table.carpetaId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get titulo => $composableBuilder(
    column: $table.titulo,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get orden => $composableBuilder(
    column: $table.orden,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get estado => $composableBuilder(
    column: $table.estado,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get estudiadoEn => $composableBuilder(
    column: $table.estudiadoEn,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get repasosHechos => $composableBuilder(
    column: $table.repasosHechos,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get proximoRepaso => $composableBuilder(
    column: $table.proximoRepaso,
    builder: (column) => ColumnFilters(column),
  );
}

class $$TemasTableOrderingComposer extends Composer<_$BaseDatos, $TemasTable> {
  $$TemasTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get actualizadoEn => $composableBuilder(
    column: $table.actualizadoEn,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get borrado => $composableBuilder(
    column: $table.borrado,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get asignaturaId => $composableBuilder(
    column: $table.asignaturaId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get carpetaId => $composableBuilder(
    column: $table.carpetaId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get titulo => $composableBuilder(
    column: $table.titulo,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get orden => $composableBuilder(
    column: $table.orden,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get estado => $composableBuilder(
    column: $table.estado,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get estudiadoEn => $composableBuilder(
    column: $table.estudiadoEn,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get repasosHechos => $composableBuilder(
    column: $table.repasosHechos,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get proximoRepaso => $composableBuilder(
    column: $table.proximoRepaso,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$TemasTableAnnotationComposer
    extends Composer<_$BaseDatos, $TemasTable> {
  $$TemasTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<DateTime> get actualizadoEn => $composableBuilder(
    column: $table.actualizadoEn,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get borrado =>
      $composableBuilder(column: $table.borrado, builder: (column) => column);

  GeneratedColumn<String> get asignaturaId => $composableBuilder(
    column: $table.asignaturaId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get carpetaId =>
      $composableBuilder(column: $table.carpetaId, builder: (column) => column);

  GeneratedColumn<String> get titulo =>
      $composableBuilder(column: $table.titulo, builder: (column) => column);

  GeneratedColumn<int> get orden =>
      $composableBuilder(column: $table.orden, builder: (column) => column);

  GeneratedColumn<String> get estado =>
      $composableBuilder(column: $table.estado, builder: (column) => column);

  GeneratedColumn<DateTime> get estudiadoEn => $composableBuilder(
    column: $table.estudiadoEn,
    builder: (column) => column,
  );

  GeneratedColumn<int> get repasosHechos => $composableBuilder(
    column: $table.repasosHechos,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get proximoRepaso => $composableBuilder(
    column: $table.proximoRepaso,
    builder: (column) => column,
  );
}

class $$TemasTableTableManager
    extends
        RootTableManager<
          _$BaseDatos,
          $TemasTable,
          FilaTema,
          $$TemasTableFilterComposer,
          $$TemasTableOrderingComposer,
          $$TemasTableAnnotationComposer,
          $$TemasTableCreateCompanionBuilder,
          $$TemasTableUpdateCompanionBuilder,
          (FilaTema, BaseReferences<_$BaseDatos, $TemasTable, FilaTema>),
          FilaTema,
          PrefetchHooks Function()
        > {
  $$TemasTableTableManager(_$BaseDatos db, $TemasTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TemasTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TemasTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$TemasTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<DateTime> actualizadoEn = const Value.absent(),
                Value<bool> borrado = const Value.absent(),
                Value<String> asignaturaId = const Value.absent(),
                Value<String?> carpetaId = const Value.absent(),
                Value<String> titulo = const Value.absent(),
                Value<int> orden = const Value.absent(),
                Value<String> estado = const Value.absent(),
                Value<DateTime?> estudiadoEn = const Value.absent(),
                Value<int> repasosHechos = const Value.absent(),
                Value<DateTime?> proximoRepaso = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TemasCompanion(
                id: id,
                actualizadoEn: actualizadoEn,
                borrado: borrado,
                asignaturaId: asignaturaId,
                carpetaId: carpetaId,
                titulo: titulo,
                orden: orden,
                estado: estado,
                estudiadoEn: estudiadoEn,
                repasosHechos: repasosHechos,
                proximoRepaso: proximoRepaso,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<DateTime> actualizadoEn = const Value.absent(),
                Value<bool> borrado = const Value.absent(),
                required String asignaturaId,
                Value<String?> carpetaId = const Value.absent(),
                required String titulo,
                Value<int> orden = const Value.absent(),
                Value<String> estado = const Value.absent(),
                Value<DateTime?> estudiadoEn = const Value.absent(),
                Value<int> repasosHechos = const Value.absent(),
                Value<DateTime?> proximoRepaso = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TemasCompanion.insert(
                id: id,
                actualizadoEn: actualizadoEn,
                borrado: borrado,
                asignaturaId: asignaturaId,
                carpetaId: carpetaId,
                titulo: titulo,
                orden: orden,
                estado: estado,
                estudiadoEn: estudiadoEn,
                repasosHechos: repasosHechos,
                proximoRepaso: proximoRepaso,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$TemasTable, FilaTema>(table),
                  BaseReferences<_$BaseDatos, $TemasTable, FilaTema>(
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

typedef $$TemasTableProcessedTableManager =
    ProcessedTableManager<
      _$BaseDatos,
      $TemasTable,
      FilaTema,
      $$TemasTableFilterComposer,
      $$TemasTableOrderingComposer,
      $$TemasTableAnnotationComposer,
      $$TemasTableCreateCompanionBuilder,
      $$TemasTableUpdateCompanionBuilder,
      (FilaTema, BaseReferences<_$BaseDatos, $TemasTable, FilaTema>),
      FilaTema,
      PrefetchHooks Function()
    >;
typedef $$SuenosTableCreateCompanionBuilder = SuenosCompanion Function({
  required String id,
  Value<DateTime> actualizadoEn,
  Value<bool> borrado,
  required DateTime fecha,
  required int acostarse,
  required int levantarse,
  Value<int?> calidad,
  Value<int> rowid,
});
typedef $$SuenosTableUpdateCompanionBuilder = SuenosCompanion Function({
  Value<String> id,
  Value<DateTime> actualizadoEn,
  Value<bool> borrado,
  Value<DateTime> fecha,
  Value<int> acostarse,
  Value<int> levantarse,
  Value<int?> calidad,
  Value<int> rowid,
});

class $$SuenosTableFilterComposer extends Composer<_$BaseDatos, $SuenosTable> {
  $$SuenosTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get actualizadoEn => $composableBuilder(
    column: $table.actualizadoEn,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get borrado => $composableBuilder(
    column: $table.borrado,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get fecha => $composableBuilder(
    column: $table.fecha,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get acostarse => $composableBuilder(
    column: $table.acostarse,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get levantarse => $composableBuilder(
    column: $table.levantarse,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get calidad => $composableBuilder(
    column: $table.calidad,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SuenosTableOrderingComposer
    extends Composer<_$BaseDatos, $SuenosTable> {
  $$SuenosTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get actualizadoEn => $composableBuilder(
    column: $table.actualizadoEn,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get borrado => $composableBuilder(
    column: $table.borrado,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get fecha => $composableBuilder(
    column: $table.fecha,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get acostarse => $composableBuilder(
    column: $table.acostarse,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get levantarse => $composableBuilder(
    column: $table.levantarse,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get calidad => $composableBuilder(
    column: $table.calidad,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SuenosTableAnnotationComposer
    extends Composer<_$BaseDatos, $SuenosTable> {
  $$SuenosTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<DateTime> get actualizadoEn => $composableBuilder(
    column: $table.actualizadoEn,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get borrado =>
      $composableBuilder(column: $table.borrado, builder: (column) => column);

  GeneratedColumn<DateTime> get fecha =>
      $composableBuilder(column: $table.fecha, builder: (column) => column);

  GeneratedColumn<int> get acostarse =>
      $composableBuilder(column: $table.acostarse, builder: (column) => column);

  GeneratedColumn<int> get levantarse => $composableBuilder(
    column: $table.levantarse,
    builder: (column) => column,
  );

  GeneratedColumn<int> get calidad =>
      $composableBuilder(column: $table.calidad, builder: (column) => column);
}

class $$SuenosTableTableManager
    extends
        RootTableManager<
          _$BaseDatos,
          $SuenosTable,
          FilaSueno,
          $$SuenosTableFilterComposer,
          $$SuenosTableOrderingComposer,
          $$SuenosTableAnnotationComposer,
          $$SuenosTableCreateCompanionBuilder,
          $$SuenosTableUpdateCompanionBuilder,
          (FilaSueno, BaseReferences<_$BaseDatos, $SuenosTable, FilaSueno>),
          FilaSueno,
          PrefetchHooks Function()
        > {
  $$SuenosTableTableManager(_$BaseDatos db, $SuenosTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SuenosTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SuenosTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SuenosTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<DateTime> actualizadoEn = const Value.absent(),
                Value<bool> borrado = const Value.absent(),
                Value<DateTime> fecha = const Value.absent(),
                Value<int> acostarse = const Value.absent(),
                Value<int> levantarse = const Value.absent(),
                Value<int?> calidad = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SuenosCompanion(
                id: id,
                actualizadoEn: actualizadoEn,
                borrado: borrado,
                fecha: fecha,
                acostarse: acostarse,
                levantarse: levantarse,
                calidad: calidad,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<DateTime> actualizadoEn = const Value.absent(),
                Value<bool> borrado = const Value.absent(),
                required DateTime fecha,
                required int acostarse,
                required int levantarse,
                Value<int?> calidad = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SuenosCompanion.insert(
                id: id,
                actualizadoEn: actualizadoEn,
                borrado: borrado,
                fecha: fecha,
                acostarse: acostarse,
                levantarse: levantarse,
                calidad: calidad,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SuenosTable, FilaSueno>(table),
                  BaseReferences<_$BaseDatos, $SuenosTable, FilaSueno>(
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

typedef $$SuenosTableProcessedTableManager =
    ProcessedTableManager<
      _$BaseDatos,
      $SuenosTable,
      FilaSueno,
      $$SuenosTableFilterComposer,
      $$SuenosTableOrderingComposer,
      $$SuenosTableAnnotationComposer,
      $$SuenosTableCreateCompanionBuilder,
      $$SuenosTableUpdateCompanionBuilder,
      (FilaSueno, BaseReferences<_$BaseDatos, $SuenosTable, FilaSueno>),
      FilaSueno,
      PrefetchHooks Function()
    >;
typedef $$ActividadesTableCreateCompanionBuilder =
    ActividadesCompanion Function({
      required String id,
      Value<DateTime> actualizadoEn,
      Value<bool> borrado,
      required String nombre,
      required String dias,
      required int inicio,
      required int fin,
      Value<String?> lugar,
      required String colorId,
      Value<bool> aviso,
      Value<int> rowid,
    });
typedef $$ActividadesTableUpdateCompanionBuilder =
    ActividadesCompanion Function({
      Value<String> id,
      Value<DateTime> actualizadoEn,
      Value<bool> borrado,
      Value<String> nombre,
      Value<String> dias,
      Value<int> inicio,
      Value<int> fin,
      Value<String?> lugar,
      Value<String> colorId,
      Value<bool> aviso,
      Value<int> rowid,
    });

class $$ActividadesTableFilterComposer
    extends Composer<_$BaseDatos, $ActividadesTable> {
  $$ActividadesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get actualizadoEn => $composableBuilder(
    column: $table.actualizadoEn,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get borrado => $composableBuilder(
    column: $table.borrado,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get nombre => $composableBuilder(
    column: $table.nombre,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get dias => $composableBuilder(
    column: $table.dias,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get inicio => $composableBuilder(
    column: $table.inicio,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get fin => $composableBuilder(
    column: $table.fin,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lugar => $composableBuilder(
    column: $table.lugar,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get colorId => $composableBuilder(
    column: $table.colorId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get aviso => $composableBuilder(
    column: $table.aviso,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ActividadesTableOrderingComposer
    extends Composer<_$BaseDatos, $ActividadesTable> {
  $$ActividadesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get actualizadoEn => $composableBuilder(
    column: $table.actualizadoEn,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get borrado => $composableBuilder(
    column: $table.borrado,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get nombre => $composableBuilder(
    column: $table.nombre,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get dias => $composableBuilder(
    column: $table.dias,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get inicio => $composableBuilder(
    column: $table.inicio,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get fin => $composableBuilder(
    column: $table.fin,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lugar => $composableBuilder(
    column: $table.lugar,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get colorId => $composableBuilder(
    column: $table.colorId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get aviso => $composableBuilder(
    column: $table.aviso,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ActividadesTableAnnotationComposer
    extends Composer<_$BaseDatos, $ActividadesTable> {
  $$ActividadesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<DateTime> get actualizadoEn => $composableBuilder(
    column: $table.actualizadoEn,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get borrado =>
      $composableBuilder(column: $table.borrado, builder: (column) => column);

  GeneratedColumn<String> get nombre =>
      $composableBuilder(column: $table.nombre, builder: (column) => column);

  GeneratedColumn<String> get dias =>
      $composableBuilder(column: $table.dias, builder: (column) => column);

  GeneratedColumn<int> get inicio =>
      $composableBuilder(column: $table.inicio, builder: (column) => column);

  GeneratedColumn<int> get fin =>
      $composableBuilder(column: $table.fin, builder: (column) => column);

  GeneratedColumn<String> get lugar =>
      $composableBuilder(column: $table.lugar, builder: (column) => column);

  GeneratedColumn<String> get colorId =>
      $composableBuilder(column: $table.colorId, builder: (column) => column);

  GeneratedColumn<bool> get aviso =>
      $composableBuilder(column: $table.aviso, builder: (column) => column);
}

class $$ActividadesTableTableManager
    extends
        RootTableManager<
          _$BaseDatos,
          $ActividadesTable,
          FilaActividad,
          $$ActividadesTableFilterComposer,
          $$ActividadesTableOrderingComposer,
          $$ActividadesTableAnnotationComposer,
          $$ActividadesTableCreateCompanionBuilder,
          $$ActividadesTableUpdateCompanionBuilder,
          (
            FilaActividad,
            BaseReferences<_$BaseDatos, $ActividadesTable, FilaActividad>,
          ),
          FilaActividad,
          PrefetchHooks Function()
        > {
  $$ActividadesTableTableManager(_$BaseDatos db, $ActividadesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ActividadesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ActividadesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ActividadesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<DateTime> actualizadoEn = const Value.absent(),
                Value<bool> borrado = const Value.absent(),
                Value<String> nombre = const Value.absent(),
                Value<String> dias = const Value.absent(),
                Value<int> inicio = const Value.absent(),
                Value<int> fin = const Value.absent(),
                Value<String?> lugar = const Value.absent(),
                Value<String> colorId = const Value.absent(),
                Value<bool> aviso = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ActividadesCompanion(
                id: id,
                actualizadoEn: actualizadoEn,
                borrado: borrado,
                nombre: nombre,
                dias: dias,
                inicio: inicio,
                fin: fin,
                lugar: lugar,
                colorId: colorId,
                aviso: aviso,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<DateTime> actualizadoEn = const Value.absent(),
                Value<bool> borrado = const Value.absent(),
                required String nombre,
                required String dias,
                required int inicio,
                required int fin,
                Value<String?> lugar = const Value.absent(),
                required String colorId,
                Value<bool> aviso = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ActividadesCompanion.insert(
                id: id,
                actualizadoEn: actualizadoEn,
                borrado: borrado,
                nombre: nombre,
                dias: dias,
                inicio: inicio,
                fin: fin,
                lugar: lugar,
                colorId: colorId,
                aviso: aviso,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ActividadesTable, FilaActividad>(table),
                  BaseReferences<_$BaseDatos, $ActividadesTable, FilaActividad>(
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

typedef $$ActividadesTableProcessedTableManager =
    ProcessedTableManager<
      _$BaseDatos,
      $ActividadesTable,
      FilaActividad,
      $$ActividadesTableFilterComposer,
      $$ActividadesTableOrderingComposer,
      $$ActividadesTableAnnotationComposer,
      $$ActividadesTableCreateCompanionBuilder,
      $$ActividadesTableUpdateCompanionBuilder,
      (
        FilaActividad,
        BaseReferences<_$BaseDatos, $ActividadesTable, FilaActividad>,
      ),
      FilaActividad,
      PrefetchHooks Function()
    >;
typedef $$CarpetasTableCreateCompanionBuilder = CarpetasCompanion Function({
  required String id,
  Value<DateTime> actualizadoEn,
  Value<bool> borrado,
  required String asignaturaId,
  Value<String?> padreId,
  required String nombre,
  Value<int> orden,
  Value<int> rowid,
});
typedef $$CarpetasTableUpdateCompanionBuilder = CarpetasCompanion Function({
  Value<String> id,
  Value<DateTime> actualizadoEn,
  Value<bool> borrado,
  Value<String> asignaturaId,
  Value<String?> padreId,
  Value<String> nombre,
  Value<int> orden,
  Value<int> rowid,
});

class $$CarpetasTableFilterComposer
    extends Composer<_$BaseDatos, $CarpetasTable> {
  $$CarpetasTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get actualizadoEn => $composableBuilder(
    column: $table.actualizadoEn,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get borrado => $composableBuilder(
    column: $table.borrado,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get asignaturaId => $composableBuilder(
    column: $table.asignaturaId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get padreId => $composableBuilder(
    column: $table.padreId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get nombre => $composableBuilder(
    column: $table.nombre,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get orden => $composableBuilder(
    column: $table.orden,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CarpetasTableOrderingComposer
    extends Composer<_$BaseDatos, $CarpetasTable> {
  $$CarpetasTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get actualizadoEn => $composableBuilder(
    column: $table.actualizadoEn,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get borrado => $composableBuilder(
    column: $table.borrado,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get asignaturaId => $composableBuilder(
    column: $table.asignaturaId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get padreId => $composableBuilder(
    column: $table.padreId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get nombre => $composableBuilder(
    column: $table.nombre,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get orden => $composableBuilder(
    column: $table.orden,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CarpetasTableAnnotationComposer
    extends Composer<_$BaseDatos, $CarpetasTable> {
  $$CarpetasTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<DateTime> get actualizadoEn => $composableBuilder(
    column: $table.actualizadoEn,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get borrado =>
      $composableBuilder(column: $table.borrado, builder: (column) => column);

  GeneratedColumn<String> get asignaturaId => $composableBuilder(
    column: $table.asignaturaId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get padreId =>
      $composableBuilder(column: $table.padreId, builder: (column) => column);

  GeneratedColumn<String> get nombre =>
      $composableBuilder(column: $table.nombre, builder: (column) => column);

  GeneratedColumn<int> get orden =>
      $composableBuilder(column: $table.orden, builder: (column) => column);
}

class $$CarpetasTableTableManager
    extends
        RootTableManager<
          _$BaseDatos,
          $CarpetasTable,
          FilaCarpeta,
          $$CarpetasTableFilterComposer,
          $$CarpetasTableOrderingComposer,
          $$CarpetasTableAnnotationComposer,
          $$CarpetasTableCreateCompanionBuilder,
          $$CarpetasTableUpdateCompanionBuilder,
          (
            FilaCarpeta,
            BaseReferences<_$BaseDatos, $CarpetasTable, FilaCarpeta>,
          ),
          FilaCarpeta,
          PrefetchHooks Function()
        > {
  $$CarpetasTableTableManager(_$BaseDatos db, $CarpetasTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CarpetasTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CarpetasTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CarpetasTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<DateTime> actualizadoEn = const Value.absent(),
                Value<bool> borrado = const Value.absent(),
                Value<String> asignaturaId = const Value.absent(),
                Value<String?> padreId = const Value.absent(),
                Value<String> nombre = const Value.absent(),
                Value<int> orden = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CarpetasCompanion(
                id: id,
                actualizadoEn: actualizadoEn,
                borrado: borrado,
                asignaturaId: asignaturaId,
                padreId: padreId,
                nombre: nombre,
                orden: orden,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<DateTime> actualizadoEn = const Value.absent(),
                Value<bool> borrado = const Value.absent(),
                required String asignaturaId,
                Value<String?> padreId = const Value.absent(),
                required String nombre,
                Value<int> orden = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CarpetasCompanion.insert(
                id: id,
                actualizadoEn: actualizadoEn,
                borrado: borrado,
                asignaturaId: asignaturaId,
                padreId: padreId,
                nombre: nombre,
                orden: orden,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CarpetasTable, FilaCarpeta>(table),
                  BaseReferences<_$BaseDatos, $CarpetasTable, FilaCarpeta>(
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

typedef $$CarpetasTableProcessedTableManager =
    ProcessedTableManager<
      _$BaseDatos,
      $CarpetasTable,
      FilaCarpeta,
      $$CarpetasTableFilterComposer,
      $$CarpetasTableOrderingComposer,
      $$CarpetasTableAnnotationComposer,
      $$CarpetasTableCreateCompanionBuilder,
      $$CarpetasTableUpdateCompanionBuilder,
      (FilaCarpeta, BaseReferences<_$BaseDatos, $CarpetasTable, FilaCarpeta>),
      FilaCarpeta,
      PrefetchHooks Function()
    >;
typedef $$ArchivosTableCreateCompanionBuilder = ArchivosCompanion Function({
  required String id,
  Value<DateTime> actualizadoEn,
  Value<bool> borrado,
  required String nombre,
  required String extension,
  Value<int> tamano,
  Value<String?> asignaturaId,
  Value<String?> carpetaId,
  Value<String?> temaId,
  Value<String?> huella,
  Value<int?> paginas,
  Value<int> ultimaPagina,
  Value<DateTime?> abiertoEn,
  Value<DateTime> anadidoEn,
  Value<int> rowid,
});
typedef $$ArchivosTableUpdateCompanionBuilder = ArchivosCompanion Function({
  Value<String> id,
  Value<DateTime> actualizadoEn,
  Value<bool> borrado,
  Value<String> nombre,
  Value<String> extension,
  Value<int> tamano,
  Value<String?> asignaturaId,
  Value<String?> carpetaId,
  Value<String?> temaId,
  Value<String?> huella,
  Value<int?> paginas,
  Value<int> ultimaPagina,
  Value<DateTime?> abiertoEn,
  Value<DateTime> anadidoEn,
  Value<int> rowid,
});

class $$ArchivosTableFilterComposer
    extends Composer<_$BaseDatos, $ArchivosTable> {
  $$ArchivosTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get actualizadoEn => $composableBuilder(
    column: $table.actualizadoEn,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get borrado => $composableBuilder(
    column: $table.borrado,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get nombre => $composableBuilder(
    column: $table.nombre,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get extension => $composableBuilder(
    column: $table.extension,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get tamano => $composableBuilder(
    column: $table.tamano,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get asignaturaId => $composableBuilder(
    column: $table.asignaturaId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get carpetaId => $composableBuilder(
    column: $table.carpetaId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get temaId => $composableBuilder(
    column: $table.temaId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get huella => $composableBuilder(
    column: $table.huella,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get paginas => $composableBuilder(
    column: $table.paginas,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get ultimaPagina => $composableBuilder(
    column: $table.ultimaPagina,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get abiertoEn => $composableBuilder(
    column: $table.abiertoEn,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get anadidoEn => $composableBuilder(
    column: $table.anadidoEn,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ArchivosTableOrderingComposer
    extends Composer<_$BaseDatos, $ArchivosTable> {
  $$ArchivosTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get actualizadoEn => $composableBuilder(
    column: $table.actualizadoEn,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get borrado => $composableBuilder(
    column: $table.borrado,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get nombre => $composableBuilder(
    column: $table.nombre,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get extension => $composableBuilder(
    column: $table.extension,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get tamano => $composableBuilder(
    column: $table.tamano,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get asignaturaId => $composableBuilder(
    column: $table.asignaturaId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get carpetaId => $composableBuilder(
    column: $table.carpetaId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get temaId => $composableBuilder(
    column: $table.temaId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get huella => $composableBuilder(
    column: $table.huella,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get paginas => $composableBuilder(
    column: $table.paginas,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get ultimaPagina => $composableBuilder(
    column: $table.ultimaPagina,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get abiertoEn => $composableBuilder(
    column: $table.abiertoEn,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get anadidoEn => $composableBuilder(
    column: $table.anadidoEn,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ArchivosTableAnnotationComposer
    extends Composer<_$BaseDatos, $ArchivosTable> {
  $$ArchivosTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<DateTime> get actualizadoEn => $composableBuilder(
    column: $table.actualizadoEn,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get borrado =>
      $composableBuilder(column: $table.borrado, builder: (column) => column);

  GeneratedColumn<String> get nombre =>
      $composableBuilder(column: $table.nombre, builder: (column) => column);

  GeneratedColumn<String> get extension =>
      $composableBuilder(column: $table.extension, builder: (column) => column);

  GeneratedColumn<int> get tamano =>
      $composableBuilder(column: $table.tamano, builder: (column) => column);

  GeneratedColumn<String> get asignaturaId => $composableBuilder(
    column: $table.asignaturaId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get carpetaId =>
      $composableBuilder(column: $table.carpetaId, builder: (column) => column);

  GeneratedColumn<String> get temaId =>
      $composableBuilder(column: $table.temaId, builder: (column) => column);

  GeneratedColumn<String> get huella =>
      $composableBuilder(column: $table.huella, builder: (column) => column);

  GeneratedColumn<int> get paginas =>
      $composableBuilder(column: $table.paginas, builder: (column) => column);

  GeneratedColumn<int> get ultimaPagina => $composableBuilder(
    column: $table.ultimaPagina,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get abiertoEn =>
      $composableBuilder(column: $table.abiertoEn, builder: (column) => column);

  GeneratedColumn<DateTime> get anadidoEn =>
      $composableBuilder(column: $table.anadidoEn, builder: (column) => column);
}

class $$ArchivosTableTableManager
    extends
        RootTableManager<
          _$BaseDatos,
          $ArchivosTable,
          FilaArchivo,
          $$ArchivosTableFilterComposer,
          $$ArchivosTableOrderingComposer,
          $$ArchivosTableAnnotationComposer,
          $$ArchivosTableCreateCompanionBuilder,
          $$ArchivosTableUpdateCompanionBuilder,
          (
            FilaArchivo,
            BaseReferences<_$BaseDatos, $ArchivosTable, FilaArchivo>,
          ),
          FilaArchivo,
          PrefetchHooks Function()
        > {
  $$ArchivosTableTableManager(_$BaseDatos db, $ArchivosTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ArchivosTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ArchivosTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ArchivosTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<DateTime> actualizadoEn = const Value.absent(),
                Value<bool> borrado = const Value.absent(),
                Value<String> nombre = const Value.absent(),
                Value<String> extension = const Value.absent(),
                Value<int> tamano = const Value.absent(),
                Value<String?> asignaturaId = const Value.absent(),
                Value<String?> carpetaId = const Value.absent(),
                Value<String?> temaId = const Value.absent(),
                Value<String?> huella = const Value.absent(),
                Value<int?> paginas = const Value.absent(),
                Value<int> ultimaPagina = const Value.absent(),
                Value<DateTime?> abiertoEn = const Value.absent(),
                Value<DateTime> anadidoEn = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ArchivosCompanion(
                id: id,
                actualizadoEn: actualizadoEn,
                borrado: borrado,
                nombre: nombre,
                extension: extension,
                tamano: tamano,
                asignaturaId: asignaturaId,
                carpetaId: carpetaId,
                temaId: temaId,
                huella: huella,
                paginas: paginas,
                ultimaPagina: ultimaPagina,
                abiertoEn: abiertoEn,
                anadidoEn: anadidoEn,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<DateTime> actualizadoEn = const Value.absent(),
                Value<bool> borrado = const Value.absent(),
                required String nombre,
                required String extension,
                Value<int> tamano = const Value.absent(),
                Value<String?> asignaturaId = const Value.absent(),
                Value<String?> carpetaId = const Value.absent(),
                Value<String?> temaId = const Value.absent(),
                Value<String?> huella = const Value.absent(),
                Value<int?> paginas = const Value.absent(),
                Value<int> ultimaPagina = const Value.absent(),
                Value<DateTime?> abiertoEn = const Value.absent(),
                Value<DateTime> anadidoEn = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ArchivosCompanion.insert(
                id: id,
                actualizadoEn: actualizadoEn,
                borrado: borrado,
                nombre: nombre,
                extension: extension,
                tamano: tamano,
                asignaturaId: asignaturaId,
                carpetaId: carpetaId,
                temaId: temaId,
                huella: huella,
                paginas: paginas,
                ultimaPagina: ultimaPagina,
                abiertoEn: abiertoEn,
                anadidoEn: anadidoEn,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ArchivosTable, FilaArchivo>(table),
                  BaseReferences<_$BaseDatos, $ArchivosTable, FilaArchivo>(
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

typedef $$ArchivosTableProcessedTableManager =
    ProcessedTableManager<
      _$BaseDatos,
      $ArchivosTable,
      FilaArchivo,
      $$ArchivosTableFilterComposer,
      $$ArchivosTableOrderingComposer,
      $$ArchivosTableAnnotationComposer,
      $$ArchivosTableCreateCompanionBuilder,
      $$ArchivosTableUpdateCompanionBuilder,
      (FilaArchivo, BaseReferences<_$BaseDatos, $ArchivosTable, FilaArchivo>),
      FilaArchivo,
      PrefetchHooks Function()
    >;
typedef $$AnotacionesTableCreateCompanionBuilder =
    AnotacionesCompanion Function({
      required String id,
      Value<DateTime> actualizadoEn,
      Value<bool> borrado,
      required String archivoId,
      required int pagina,
      required String tipo,
      required int color,
      Value<double> grosor,
      required String datos,
      Value<String?> texto,
      Value<DateTime> creadaEn,
      Value<int> rowid,
    });
typedef $$AnotacionesTableUpdateCompanionBuilder =
    AnotacionesCompanion Function({
      Value<String> id,
      Value<DateTime> actualizadoEn,
      Value<bool> borrado,
      Value<String> archivoId,
      Value<int> pagina,
      Value<String> tipo,
      Value<int> color,
      Value<double> grosor,
      Value<String> datos,
      Value<String?> texto,
      Value<DateTime> creadaEn,
      Value<int> rowid,
    });

class $$AnotacionesTableFilterComposer
    extends Composer<_$BaseDatos, $AnotacionesTable> {
  $$AnotacionesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get actualizadoEn => $composableBuilder(
    column: $table.actualizadoEn,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get borrado => $composableBuilder(
    column: $table.borrado,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get archivoId => $composableBuilder(
    column: $table.archivoId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get pagina => $composableBuilder(
    column: $table.pagina,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get tipo => $composableBuilder(
    column: $table.tipo,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get color => $composableBuilder(
    column: $table.color,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get grosor => $composableBuilder(
    column: $table.grosor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get datos => $composableBuilder(
    column: $table.datos,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get texto => $composableBuilder(
    column: $table.texto,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get creadaEn => $composableBuilder(
    column: $table.creadaEn,
    builder: (column) => ColumnFilters(column),
  );
}

class $$AnotacionesTableOrderingComposer
    extends Composer<_$BaseDatos, $AnotacionesTable> {
  $$AnotacionesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get actualizadoEn => $composableBuilder(
    column: $table.actualizadoEn,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get borrado => $composableBuilder(
    column: $table.borrado,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get archivoId => $composableBuilder(
    column: $table.archivoId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get pagina => $composableBuilder(
    column: $table.pagina,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tipo => $composableBuilder(
    column: $table.tipo,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get color => $composableBuilder(
    column: $table.color,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get grosor => $composableBuilder(
    column: $table.grosor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get datos => $composableBuilder(
    column: $table.datos,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get texto => $composableBuilder(
    column: $table.texto,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get creadaEn => $composableBuilder(
    column: $table.creadaEn,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$AnotacionesTableAnnotationComposer
    extends Composer<_$BaseDatos, $AnotacionesTable> {
  $$AnotacionesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<DateTime> get actualizadoEn => $composableBuilder(
    column: $table.actualizadoEn,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get borrado =>
      $composableBuilder(column: $table.borrado, builder: (column) => column);

  GeneratedColumn<String> get archivoId =>
      $composableBuilder(column: $table.archivoId, builder: (column) => column);

  GeneratedColumn<int> get pagina =>
      $composableBuilder(column: $table.pagina, builder: (column) => column);

  GeneratedColumn<String> get tipo =>
      $composableBuilder(column: $table.tipo, builder: (column) => column);

  GeneratedColumn<int> get color =>
      $composableBuilder(column: $table.color, builder: (column) => column);

  GeneratedColumn<double> get grosor =>
      $composableBuilder(column: $table.grosor, builder: (column) => column);

  GeneratedColumn<String> get datos =>
      $composableBuilder(column: $table.datos, builder: (column) => column);

  GeneratedColumn<String> get texto =>
      $composableBuilder(column: $table.texto, builder: (column) => column);

  GeneratedColumn<DateTime> get creadaEn =>
      $composableBuilder(column: $table.creadaEn, builder: (column) => column);
}

class $$AnotacionesTableTableManager
    extends
        RootTableManager<
          _$BaseDatos,
          $AnotacionesTable,
          FilaAnotacion,
          $$AnotacionesTableFilterComposer,
          $$AnotacionesTableOrderingComposer,
          $$AnotacionesTableAnnotationComposer,
          $$AnotacionesTableCreateCompanionBuilder,
          $$AnotacionesTableUpdateCompanionBuilder,
          (
            FilaAnotacion,
            BaseReferences<_$BaseDatos, $AnotacionesTable, FilaAnotacion>,
          ),
          FilaAnotacion,
          PrefetchHooks Function()
        > {
  $$AnotacionesTableTableManager(_$BaseDatos db, $AnotacionesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AnotacionesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AnotacionesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AnotacionesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<DateTime> actualizadoEn = const Value.absent(),
                Value<bool> borrado = const Value.absent(),
                Value<String> archivoId = const Value.absent(),
                Value<int> pagina = const Value.absent(),
                Value<String> tipo = const Value.absent(),
                Value<int> color = const Value.absent(),
                Value<double> grosor = const Value.absent(),
                Value<String> datos = const Value.absent(),
                Value<String?> texto = const Value.absent(),
                Value<DateTime> creadaEn = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AnotacionesCompanion(
                id: id,
                actualizadoEn: actualizadoEn,
                borrado: borrado,
                archivoId: archivoId,
                pagina: pagina,
                tipo: tipo,
                color: color,
                grosor: grosor,
                datos: datos,
                texto: texto,
                creadaEn: creadaEn,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<DateTime> actualizadoEn = const Value.absent(),
                Value<bool> borrado = const Value.absent(),
                required String archivoId,
                required int pagina,
                required String tipo,
                required int color,
                Value<double> grosor = const Value.absent(),
                required String datos,
                Value<String?> texto = const Value.absent(),
                Value<DateTime> creadaEn = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AnotacionesCompanion.insert(
                id: id,
                actualizadoEn: actualizadoEn,
                borrado: borrado,
                archivoId: archivoId,
                pagina: pagina,
                tipo: tipo,
                color: color,
                grosor: grosor,
                datos: datos,
                texto: texto,
                creadaEn: creadaEn,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$AnotacionesTable, FilaAnotacion>(table),
                  BaseReferences<_$BaseDatos, $AnotacionesTable, FilaAnotacion>(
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

typedef $$AnotacionesTableProcessedTableManager =
    ProcessedTableManager<
      _$BaseDatos,
      $AnotacionesTable,
      FilaAnotacion,
      $$AnotacionesTableFilterComposer,
      $$AnotacionesTableOrderingComposer,
      $$AnotacionesTableAnnotationComposer,
      $$AnotacionesTableCreateCompanionBuilder,
      $$AnotacionesTableUpdateCompanionBuilder,
      (
        FilaAnotacion,
        BaseReferences<_$BaseDatos, $AnotacionesTable, FilaAnotacion>,
      ),
      FilaAnotacion,
      PrefetchHooks Function()
    >;
typedef $$DiarioClaseTableCreateCompanionBuilder =
    DiarioClaseCompanion Function({
      required String id,
      Value<DateTime> actualizadoEn,
      Value<bool> borrado,
      required String asignaturaId,
      required DateTime fecha,
      required String texto,
      Value<int> rowid,
    });
typedef $$DiarioClaseTableUpdateCompanionBuilder =
    DiarioClaseCompanion Function({
      Value<String> id,
      Value<DateTime> actualizadoEn,
      Value<bool> borrado,
      Value<String> asignaturaId,
      Value<DateTime> fecha,
      Value<String> texto,
      Value<int> rowid,
    });

class $$DiarioClaseTableFilterComposer
    extends Composer<_$BaseDatos, $DiarioClaseTable> {
  $$DiarioClaseTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get actualizadoEn => $composableBuilder(
    column: $table.actualizadoEn,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get borrado => $composableBuilder(
    column: $table.borrado,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get asignaturaId => $composableBuilder(
    column: $table.asignaturaId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get fecha => $composableBuilder(
    column: $table.fecha,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get texto => $composableBuilder(
    column: $table.texto,
    builder: (column) => ColumnFilters(column),
  );
}

class $$DiarioClaseTableOrderingComposer
    extends Composer<_$BaseDatos, $DiarioClaseTable> {
  $$DiarioClaseTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get actualizadoEn => $composableBuilder(
    column: $table.actualizadoEn,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get borrado => $composableBuilder(
    column: $table.borrado,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get asignaturaId => $composableBuilder(
    column: $table.asignaturaId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get fecha => $composableBuilder(
    column: $table.fecha,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get texto => $composableBuilder(
    column: $table.texto,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$DiarioClaseTableAnnotationComposer
    extends Composer<_$BaseDatos, $DiarioClaseTable> {
  $$DiarioClaseTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<DateTime> get actualizadoEn => $composableBuilder(
    column: $table.actualizadoEn,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get borrado =>
      $composableBuilder(column: $table.borrado, builder: (column) => column);

  GeneratedColumn<String> get asignaturaId => $composableBuilder(
    column: $table.asignaturaId,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get fecha =>
      $composableBuilder(column: $table.fecha, builder: (column) => column);

  GeneratedColumn<String> get texto =>
      $composableBuilder(column: $table.texto, builder: (column) => column);
}

class $$DiarioClaseTableTableManager
    extends
        RootTableManager<
          _$BaseDatos,
          $DiarioClaseTable,
          FilaDiarioClase,
          $$DiarioClaseTableFilterComposer,
          $$DiarioClaseTableOrderingComposer,
          $$DiarioClaseTableAnnotationComposer,
          $$DiarioClaseTableCreateCompanionBuilder,
          $$DiarioClaseTableUpdateCompanionBuilder,
          (
            FilaDiarioClase,
            BaseReferences<_$BaseDatos, $DiarioClaseTable, FilaDiarioClase>,
          ),
          FilaDiarioClase,
          PrefetchHooks Function()
        > {
  $$DiarioClaseTableTableManager(_$BaseDatos db, $DiarioClaseTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DiarioClaseTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DiarioClaseTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DiarioClaseTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<DateTime> actualizadoEn = const Value.absent(),
                Value<bool> borrado = const Value.absent(),
                Value<String> asignaturaId = const Value.absent(),
                Value<DateTime> fecha = const Value.absent(),
                Value<String> texto = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DiarioClaseCompanion(
                id: id,
                actualizadoEn: actualizadoEn,
                borrado: borrado,
                asignaturaId: asignaturaId,
                fecha: fecha,
                texto: texto,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<DateTime> actualizadoEn = const Value.absent(),
                Value<bool> borrado = const Value.absent(),
                required String asignaturaId,
                required DateTime fecha,
                required String texto,
                Value<int> rowid = const Value.absent(),
              }) => DiarioClaseCompanion.insert(
                id: id,
                actualizadoEn: actualizadoEn,
                borrado: borrado,
                asignaturaId: asignaturaId,
                fecha: fecha,
                texto: texto,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$DiarioClaseTable, FilaDiarioClase>(table),
                  BaseReferences<
                    _$BaseDatos,
                    $DiarioClaseTable,
                    FilaDiarioClase
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$DiarioClaseTableProcessedTableManager =
    ProcessedTableManager<
      _$BaseDatos,
      $DiarioClaseTable,
      FilaDiarioClase,
      $$DiarioClaseTableFilterComposer,
      $$DiarioClaseTableOrderingComposer,
      $$DiarioClaseTableAnnotationComposer,
      $$DiarioClaseTableCreateCompanionBuilder,
      $$DiarioClaseTableUpdateCompanionBuilder,
      (
        FilaDiarioClase,
        BaseReferences<_$BaseDatos, $DiarioClaseTable, FilaDiarioClase>,
      ),
      FilaDiarioClase,
      PrefetchHooks Function()
    >;
typedef $$PlanesTableCreateCompanionBuilder = PlanesCompanion Function({
  required String id,
  Value<DateTime> actualizadoEn,
  Value<bool> borrado,
  required String tipo,
  required String clave,
  Value<String> texto,
  Value<int?> valor,
  Value<String> datos,
  Value<bool> hecho,
  Value<int> orden,
  Value<DateTime> creado,
  Value<int> rowid,
});
typedef $$PlanesTableUpdateCompanionBuilder = PlanesCompanion Function({
  Value<String> id,
  Value<DateTime> actualizadoEn,
  Value<bool> borrado,
  Value<String> tipo,
  Value<String> clave,
  Value<String> texto,
  Value<int?> valor,
  Value<String> datos,
  Value<bool> hecho,
  Value<int> orden,
  Value<DateTime> creado,
  Value<int> rowid,
});

class $$PlanesTableFilterComposer extends Composer<_$BaseDatos, $PlanesTable> {
  $$PlanesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get actualizadoEn => $composableBuilder(
    column: $table.actualizadoEn,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get borrado => $composableBuilder(
    column: $table.borrado,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get tipo => $composableBuilder(
    column: $table.tipo,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get clave => $composableBuilder(
    column: $table.clave,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get texto => $composableBuilder(
    column: $table.texto,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get valor => $composableBuilder(
    column: $table.valor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get datos => $composableBuilder(
    column: $table.datos,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get hecho => $composableBuilder(
    column: $table.hecho,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get orden => $composableBuilder(
    column: $table.orden,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get creado => $composableBuilder(
    column: $table.creado,
    builder: (column) => ColumnFilters(column),
  );
}

class $$PlanesTableOrderingComposer
    extends Composer<_$BaseDatos, $PlanesTable> {
  $$PlanesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get actualizadoEn => $composableBuilder(
    column: $table.actualizadoEn,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get borrado => $composableBuilder(
    column: $table.borrado,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tipo => $composableBuilder(
    column: $table.tipo,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get clave => $composableBuilder(
    column: $table.clave,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get texto => $composableBuilder(
    column: $table.texto,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get valor => $composableBuilder(
    column: $table.valor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get datos => $composableBuilder(
    column: $table.datos,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get hecho => $composableBuilder(
    column: $table.hecho,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get orden => $composableBuilder(
    column: $table.orden,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get creado => $composableBuilder(
    column: $table.creado,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PlanesTableAnnotationComposer
    extends Composer<_$BaseDatos, $PlanesTable> {
  $$PlanesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<DateTime> get actualizadoEn => $composableBuilder(
    column: $table.actualizadoEn,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get borrado =>
      $composableBuilder(column: $table.borrado, builder: (column) => column);

  GeneratedColumn<String> get tipo =>
      $composableBuilder(column: $table.tipo, builder: (column) => column);

  GeneratedColumn<String> get clave =>
      $composableBuilder(column: $table.clave, builder: (column) => column);

  GeneratedColumn<String> get texto =>
      $composableBuilder(column: $table.texto, builder: (column) => column);

  GeneratedColumn<int> get valor =>
      $composableBuilder(column: $table.valor, builder: (column) => column);

  GeneratedColumn<String> get datos =>
      $composableBuilder(column: $table.datos, builder: (column) => column);

  GeneratedColumn<bool> get hecho =>
      $composableBuilder(column: $table.hecho, builder: (column) => column);

  GeneratedColumn<int> get orden =>
      $composableBuilder(column: $table.orden, builder: (column) => column);

  GeneratedColumn<DateTime> get creado =>
      $composableBuilder(column: $table.creado, builder: (column) => column);
}

class $$PlanesTableTableManager
    extends
        RootTableManager<
          _$BaseDatos,
          $PlanesTable,
          FilaPlan,
          $$PlanesTableFilterComposer,
          $$PlanesTableOrderingComposer,
          $$PlanesTableAnnotationComposer,
          $$PlanesTableCreateCompanionBuilder,
          $$PlanesTableUpdateCompanionBuilder,
          (FilaPlan, BaseReferences<_$BaseDatos, $PlanesTable, FilaPlan>),
          FilaPlan,
          PrefetchHooks Function()
        > {
  $$PlanesTableTableManager(_$BaseDatos db, $PlanesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PlanesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PlanesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PlanesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<DateTime> actualizadoEn = const Value.absent(),
                Value<bool> borrado = const Value.absent(),
                Value<String> tipo = const Value.absent(),
                Value<String> clave = const Value.absent(),
                Value<String> texto = const Value.absent(),
                Value<int?> valor = const Value.absent(),
                Value<String> datos = const Value.absent(),
                Value<bool> hecho = const Value.absent(),
                Value<int> orden = const Value.absent(),
                Value<DateTime> creado = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PlanesCompanion(
                id: id,
                actualizadoEn: actualizadoEn,
                borrado: borrado,
                tipo: tipo,
                clave: clave,
                texto: texto,
                valor: valor,
                datos: datos,
                hecho: hecho,
                orden: orden,
                creado: creado,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<DateTime> actualizadoEn = const Value.absent(),
                Value<bool> borrado = const Value.absent(),
                required String tipo,
                required String clave,
                Value<String> texto = const Value.absent(),
                Value<int?> valor = const Value.absent(),
                Value<String> datos = const Value.absent(),
                Value<bool> hecho = const Value.absent(),
                Value<int> orden = const Value.absent(),
                Value<DateTime> creado = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PlanesCompanion.insert(
                id: id,
                actualizadoEn: actualizadoEn,
                borrado: borrado,
                tipo: tipo,
                clave: clave,
                texto: texto,
                valor: valor,
                datos: datos,
                hecho: hecho,
                orden: orden,
                creado: creado,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PlanesTable, FilaPlan>(table),
                  BaseReferences<_$BaseDatos, $PlanesTable, FilaPlan>(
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

typedef $$PlanesTableProcessedTableManager =
    ProcessedTableManager<
      _$BaseDatos,
      $PlanesTable,
      FilaPlan,
      $$PlanesTableFilterComposer,
      $$PlanesTableOrderingComposer,
      $$PlanesTableAnnotationComposer,
      $$PlanesTableCreateCompanionBuilder,
      $$PlanesTableUpdateCompanionBuilder,
      (FilaPlan, BaseReferences<_$BaseDatos, $PlanesTable, FilaPlan>),
      FilaPlan,
      PrefetchHooks Function()
    >;
typedef $$MovimientosCarteraTableCreateCompanionBuilder =
    MovimientosCarteraCompanion Function({
      required String id,
      Value<DateTime> actualizadoEn,
      Value<bool> borrado,
      required DateTime fecha,
      required String tipo,
      required int minutos,
      Value<String?> app,
      Value<String> motivo,
      Value<int> rowid,
    });
typedef $$MovimientosCarteraTableUpdateCompanionBuilder =
    MovimientosCarteraCompanion Function({
      Value<String> id,
      Value<DateTime> actualizadoEn,
      Value<bool> borrado,
      Value<DateTime> fecha,
      Value<String> tipo,
      Value<int> minutos,
      Value<String?> app,
      Value<String> motivo,
      Value<int> rowid,
    });

class $$MovimientosCarteraTableFilterComposer
    extends Composer<_$BaseDatos, $MovimientosCarteraTable> {
  $$MovimientosCarteraTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get actualizadoEn => $composableBuilder(
    column: $table.actualizadoEn,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get borrado => $composableBuilder(
    column: $table.borrado,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get fecha => $composableBuilder(
    column: $table.fecha,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get tipo => $composableBuilder(
    column: $table.tipo,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get minutos => $composableBuilder(
    column: $table.minutos,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get app => $composableBuilder(
    column: $table.app,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get motivo => $composableBuilder(
    column: $table.motivo,
    builder: (column) => ColumnFilters(column),
  );
}

class $$MovimientosCarteraTableOrderingComposer
    extends Composer<_$BaseDatos, $MovimientosCarteraTable> {
  $$MovimientosCarteraTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get actualizadoEn => $composableBuilder(
    column: $table.actualizadoEn,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get borrado => $composableBuilder(
    column: $table.borrado,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get fecha => $composableBuilder(
    column: $table.fecha,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tipo => $composableBuilder(
    column: $table.tipo,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get minutos => $composableBuilder(
    column: $table.minutos,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get app => $composableBuilder(
    column: $table.app,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get motivo => $composableBuilder(
    column: $table.motivo,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$MovimientosCarteraTableAnnotationComposer
    extends Composer<_$BaseDatos, $MovimientosCarteraTable> {
  $$MovimientosCarteraTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<DateTime> get actualizadoEn => $composableBuilder(
    column: $table.actualizadoEn,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get borrado =>
      $composableBuilder(column: $table.borrado, builder: (column) => column);

  GeneratedColumn<DateTime> get fecha =>
      $composableBuilder(column: $table.fecha, builder: (column) => column);

  GeneratedColumn<String> get tipo =>
      $composableBuilder(column: $table.tipo, builder: (column) => column);

  GeneratedColumn<int> get minutos =>
      $composableBuilder(column: $table.minutos, builder: (column) => column);

  GeneratedColumn<String> get app =>
      $composableBuilder(column: $table.app, builder: (column) => column);

  GeneratedColumn<String> get motivo =>
      $composableBuilder(column: $table.motivo, builder: (column) => column);
}

class $$MovimientosCarteraTableTableManager
    extends
        RootTableManager<
          _$BaseDatos,
          $MovimientosCarteraTable,
          FilaMovimiento,
          $$MovimientosCarteraTableFilterComposer,
          $$MovimientosCarteraTableOrderingComposer,
          $$MovimientosCarteraTableAnnotationComposer,
          $$MovimientosCarteraTableCreateCompanionBuilder,
          $$MovimientosCarteraTableUpdateCompanionBuilder,
          (
            FilaMovimiento,
            BaseReferences<
              _$BaseDatos,
              $MovimientosCarteraTable,
              FilaMovimiento
            >,
          ),
          FilaMovimiento,
          PrefetchHooks Function()
        > {
  $$MovimientosCarteraTableTableManager(
    _$BaseDatos db,
    $MovimientosCarteraTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MovimientosCarteraTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MovimientosCarteraTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MovimientosCarteraTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<DateTime> actualizadoEn = const Value.absent(),
                Value<bool> borrado = const Value.absent(),
                Value<DateTime> fecha = const Value.absent(),
                Value<String> tipo = const Value.absent(),
                Value<int> minutos = const Value.absent(),
                Value<String?> app = const Value.absent(),
                Value<String> motivo = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MovimientosCarteraCompanion(
                id: id,
                actualizadoEn: actualizadoEn,
                borrado: borrado,
                fecha: fecha,
                tipo: tipo,
                minutos: minutos,
                app: app,
                motivo: motivo,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<DateTime> actualizadoEn = const Value.absent(),
                Value<bool> borrado = const Value.absent(),
                required DateTime fecha,
                required String tipo,
                required int minutos,
                Value<String?> app = const Value.absent(),
                Value<String> motivo = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MovimientosCarteraCompanion.insert(
                id: id,
                actualizadoEn: actualizadoEn,
                borrado: borrado,
                fecha: fecha,
                tipo: tipo,
                minutos: minutos,
                app: app,
                motivo: motivo,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$MovimientosCarteraTable, FilaMovimiento>(table),
                  BaseReferences<
                    _$BaseDatos,
                    $MovimientosCarteraTable,
                    FilaMovimiento
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$MovimientosCarteraTableProcessedTableManager =
    ProcessedTableManager<
      _$BaseDatos,
      $MovimientosCarteraTable,
      FilaMovimiento,
      $$MovimientosCarteraTableFilterComposer,
      $$MovimientosCarteraTableOrderingComposer,
      $$MovimientosCarteraTableAnnotationComposer,
      $$MovimientosCarteraTableCreateCompanionBuilder,
      $$MovimientosCarteraTableUpdateCompanionBuilder,
      (
        FilaMovimiento,
        BaseReferences<_$BaseDatos, $MovimientosCarteraTable, FilaMovimiento>,
      ),
      FilaMovimiento,
      PrefetchHooks Function()
    >;

class $BaseDatosManager {
  final _$BaseDatos _db;
  $BaseDatosManager(this._db);
  $$AsignaturasTableTableManager get asignaturas =>
      $$AsignaturasTableTableManager(_db, _db.asignaturas);
  $$ClasesTableTableManager get clases =>
      $$ClasesTableTableManager(_db, _db.clases);
  $$TareasTableTableManager get tareas =>
      $$TareasTableTableManager(_db, _db.tareas);
  $$DiasSinClaseTableTableManager get diasSinClase =>
      $$DiasSinClaseTableTableManager(_db, _db.diasSinClase);
  $$CuentasAtrasTableTableManager get cuentasAtras =>
      $$CuentasAtrasTableTableManager(_db, _db.cuentasAtras);
  $$NotasTableTableManager get notas =>
      $$NotasTableTableManager(_db, _db.notas);
  $$HabitosTableTableManager get habitos =>
      $$HabitosTableTableManager(_db, _db.habitos);
  $$RegistrosHabitoTableTableManager get registrosHabito =>
      $$RegistrosHabitoTableTableManager(_db, _db.registrosHabito);
  $$SesionesEstudioTableTableManager get sesionesEstudio =>
      $$SesionesEstudioTableTableManager(_db, _db.sesionesEstudio);
  $$EntradasDiarioTableTableManager get entradasDiario =>
      $$EntradasDiarioTableTableManager(_db, _db.entradasDiario);
  $$LibrosTableTableManager get libros =>
      $$LibrosTableTableManager(_db, _db.libros);
  $$MetasTableTableManager get metas =>
      $$MetasTableTableManager(_db, _db.metas);
  $$TemasTableTableManager get temas =>
      $$TemasTableTableManager(_db, _db.temas);
  $$SuenosTableTableManager get suenos =>
      $$SuenosTableTableManager(_db, _db.suenos);
  $$ActividadesTableTableManager get actividades =>
      $$ActividadesTableTableManager(_db, _db.actividades);
  $$CarpetasTableTableManager get carpetas =>
      $$CarpetasTableTableManager(_db, _db.carpetas);
  $$ArchivosTableTableManager get archivos =>
      $$ArchivosTableTableManager(_db, _db.archivos);
  $$AnotacionesTableTableManager get anotaciones =>
      $$AnotacionesTableTableManager(_db, _db.anotaciones);
  $$DiarioClaseTableTableManager get diarioClase =>
      $$DiarioClaseTableTableManager(_db, _db.diarioClase);
  $$PlanesTableTableManager get planes =>
      $$PlanesTableTableManager(_db, _db.planes);
  $$MovimientosCarteraTableTableManager get movimientosCartera =>
      $$MovimientosCarteraTableTableManager(_db, _db.movimientosCartera);
}
