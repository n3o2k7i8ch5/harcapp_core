// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'published_songs_db.dart';

// ignore_for_file: type=lint
class $SongsTable extends Songs with TableInfo<$SongsTable, SongRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SongsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<SongPool, String> pool =
      GeneratedColumn<String>(
        'pool',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<SongPool>($SongsTable.$converterpool);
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
  static const VerificationMeta _headerMapMeta = const VerificationMeta(
    'headerMap',
  );
  @override
  late final GeneratedColumn<String> headerMap = GeneratedColumn<String>(
    'header_map',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _hasChordsMeta = const VerificationMeta(
    'hasChords',
  );
  @override
  late final GeneratedColumn<bool> hasChords = GeneratedColumn<bool>(
    'has_chords',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("has_chords" IN (0, 1))',
    ),
  );
  static const VerificationMeta _bodyMeta = const VerificationMeta('body');
  @override
  late final GeneratedColumn<Uint8List> body = GeneratedColumn<Uint8List>(
    'body',
    aliasedName,
    false,
    type: DriftSqlType.blob,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _searchTextMeta = const VerificationMeta(
    'searchText',
  );
  @override
  late final GeneratedColumn<String> searchText = GeneratedColumn<String>(
    'search_text',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    pool,
    position,
    headerMap,
    hasChords,
    body,
    searchText,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'songs';
  @override
  VerificationContext validateIntegrity(
    Insertable<SongRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('position')) {
      context.handle(
        _positionMeta,
        position.isAcceptableOrUnknown(data['position']!, _positionMeta),
      );
    } else if (isInserting) {
      context.missing(_positionMeta);
    }
    if (data.containsKey('header_map')) {
      context.handle(
        _headerMapMeta,
        headerMap.isAcceptableOrUnknown(data['header_map']!, _headerMapMeta),
      );
    } else if (isInserting) {
      context.missing(_headerMapMeta);
    }
    if (data.containsKey('has_chords')) {
      context.handle(
        _hasChordsMeta,
        hasChords.isAcceptableOrUnknown(data['has_chords']!, _hasChordsMeta),
      );
    } else if (isInserting) {
      context.missing(_hasChordsMeta);
    }
    if (data.containsKey('body')) {
      context.handle(
        _bodyMeta,
        body.isAcceptableOrUnknown(data['body']!, _bodyMeta),
      );
    } else if (isInserting) {
      context.missing(_bodyMeta);
    }
    if (data.containsKey('search_text')) {
      context.handle(
        _searchTextMeta,
        searchText.isAcceptableOrUnknown(data['search_text']!, _searchTextMeta),
      );
    } else if (isInserting) {
      context.missing(_searchTextMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SongRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SongRow(
      id:
          attachedDatabase.typeMapping.read(
            DriftSqlType.string,
            data['${effectivePrefix}id'],
          )!,
      pool: $SongsTable.$converterpool.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}pool'],
        )!,
      ),
      position:
          attachedDatabase.typeMapping.read(
            DriftSqlType.int,
            data['${effectivePrefix}position'],
          )!,
      headerMap:
          attachedDatabase.typeMapping.read(
            DriftSqlType.string,
            data['${effectivePrefix}header_map'],
          )!,
      hasChords:
          attachedDatabase.typeMapping.read(
            DriftSqlType.bool,
            data['${effectivePrefix}has_chords'],
          )!,
      body:
          attachedDatabase.typeMapping.read(
            DriftSqlType.blob,
            data['${effectivePrefix}body'],
          )!,
      searchText:
          attachedDatabase.typeMapping.read(
            DriftSqlType.string,
            data['${effectivePrefix}search_text'],
          )!,
    );
  }

  @override
  $SongsTable createAlias(String alias) {
    return $SongsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<SongPool, String, String> $converterpool =
      const EnumNameConverter<SongPool>(SongPool.values);
}

class SongRow extends DataClass implements Insertable<SongRow> {
  final String id;
  final SongPool pool;

  /// Miejsce w puli — kolejność śpiewnika.
  final int position;

  /// Mapa piosenki bez części i refrenu (JSON) — z niej nagłówek.
  final String headerMap;
  final bool hasChords;

  /// Części i refren piosenki, spakowany JSON (`encodeSongBody`). Z nagłówkiem
  /// daje całą mapę piosenki (`songMapOf`).
  final Uint8List body;

  /// Słowa piosenki po `searchableString` — do szukania po tekście.
  final String searchText;
  const SongRow({
    required this.id,
    required this.pool,
    required this.position,
    required this.headerMap,
    required this.hasChords,
    required this.body,
    required this.searchText,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    {
      map['pool'] = Variable<String>($SongsTable.$converterpool.toSql(pool));
    }
    map['position'] = Variable<int>(position);
    map['header_map'] = Variable<String>(headerMap);
    map['has_chords'] = Variable<bool>(hasChords);
    map['body'] = Variable<Uint8List>(body);
    map['search_text'] = Variable<String>(searchText);
    return map;
  }

  SongsCompanion toCompanion(bool nullToAbsent) {
    return SongsCompanion(
      id: Value(id),
      pool: Value(pool),
      position: Value(position),
      headerMap: Value(headerMap),
      hasChords: Value(hasChords),
      body: Value(body),
      searchText: Value(searchText),
    );
  }

  factory SongRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SongRow(
      id: serializer.fromJson<String>(json['id']),
      pool: $SongsTable.$converterpool.fromJson(
        serializer.fromJson<String>(json['pool']),
      ),
      position: serializer.fromJson<int>(json['position']),
      headerMap: serializer.fromJson<String>(json['headerMap']),
      hasChords: serializer.fromJson<bool>(json['hasChords']),
      body: serializer.fromJson<Uint8List>(json['body']),
      searchText: serializer.fromJson<String>(json['searchText']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'pool': serializer.toJson<String>(
        $SongsTable.$converterpool.toJson(pool),
      ),
      'position': serializer.toJson<int>(position),
      'headerMap': serializer.toJson<String>(headerMap),
      'hasChords': serializer.toJson<bool>(hasChords),
      'body': serializer.toJson<Uint8List>(body),
      'searchText': serializer.toJson<String>(searchText),
    };
  }

  SongRow copyWith({
    String? id,
    SongPool? pool,
    int? position,
    String? headerMap,
    bool? hasChords,
    Uint8List? body,
    String? searchText,
  }) => SongRow(
    id: id ?? this.id,
    pool: pool ?? this.pool,
    position: position ?? this.position,
    headerMap: headerMap ?? this.headerMap,
    hasChords: hasChords ?? this.hasChords,
    body: body ?? this.body,
    searchText: searchText ?? this.searchText,
  );
  SongRow copyWithCompanion(SongsCompanion data) {
    return SongRow(
      id: data.id.present ? data.id.value : this.id,
      pool: data.pool.present ? data.pool.value : this.pool,
      position: data.position.present ? data.position.value : this.position,
      headerMap: data.headerMap.present ? data.headerMap.value : this.headerMap,
      hasChords: data.hasChords.present ? data.hasChords.value : this.hasChords,
      body: data.body.present ? data.body.value : this.body,
      searchText:
          data.searchText.present ? data.searchText.value : this.searchText,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SongRow(')
          ..write('id: $id, ')
          ..write('pool: $pool, ')
          ..write('position: $position, ')
          ..write('headerMap: $headerMap, ')
          ..write('hasChords: $hasChords, ')
          ..write('body: $body, ')
          ..write('searchText: $searchText')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    pool,
    position,
    headerMap,
    hasChords,
    $driftBlobEquality.hash(body),
    searchText,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SongRow &&
          other.id == this.id &&
          other.pool == this.pool &&
          other.position == this.position &&
          other.headerMap == this.headerMap &&
          other.hasChords == this.hasChords &&
          $driftBlobEquality.equals(other.body, this.body) &&
          other.searchText == this.searchText);
}

class SongsCompanion extends UpdateCompanion<SongRow> {
  final Value<String> id;
  final Value<SongPool> pool;
  final Value<int> position;
  final Value<String> headerMap;
  final Value<bool> hasChords;
  final Value<Uint8List> body;
  final Value<String> searchText;
  final Value<int> rowid;
  const SongsCompanion({
    this.id = const Value.absent(),
    this.pool = const Value.absent(),
    this.position = const Value.absent(),
    this.headerMap = const Value.absent(),
    this.hasChords = const Value.absent(),
    this.body = const Value.absent(),
    this.searchText = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SongsCompanion.insert({
    required String id,
    required SongPool pool,
    required int position,
    required String headerMap,
    required bool hasChords,
    required Uint8List body,
    required String searchText,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       pool = Value(pool),
       position = Value(position),
       headerMap = Value(headerMap),
       hasChords = Value(hasChords),
       body = Value(body),
       searchText = Value(searchText);
  static Insertable<SongRow> custom({
    Expression<String>? id,
    Expression<String>? pool,
    Expression<int>? position,
    Expression<String>? headerMap,
    Expression<bool>? hasChords,
    Expression<Uint8List>? body,
    Expression<String>? searchText,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (pool != null) 'pool': pool,
      if (position != null) 'position': position,
      if (headerMap != null) 'header_map': headerMap,
      if (hasChords != null) 'has_chords': hasChords,
      if (body != null) 'body': body,
      if (searchText != null) 'search_text': searchText,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SongsCompanion copyWith({
    Value<String>? id,
    Value<SongPool>? pool,
    Value<int>? position,
    Value<String>? headerMap,
    Value<bool>? hasChords,
    Value<Uint8List>? body,
    Value<String>? searchText,
    Value<int>? rowid,
  }) {
    return SongsCompanion(
      id: id ?? this.id,
      pool: pool ?? this.pool,
      position: position ?? this.position,
      headerMap: headerMap ?? this.headerMap,
      hasChords: hasChords ?? this.hasChords,
      body: body ?? this.body,
      searchText: searchText ?? this.searchText,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (pool.present) {
      map['pool'] = Variable<String>(
        $SongsTable.$converterpool.toSql(pool.value),
      );
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    if (headerMap.present) {
      map['header_map'] = Variable<String>(headerMap.value);
    }
    if (hasChords.present) {
      map['has_chords'] = Variable<bool>(hasChords.value);
    }
    if (body.present) {
      map['body'] = Variable<Uint8List>(body.value);
    }
    if (searchText.present) {
      map['search_text'] = Variable<String>(searchText.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SongsCompanion(')
          ..write('id: $id, ')
          ..write('pool: $pool, ')
          ..write('position: $position, ')
          ..write('headerMap: $headerMap, ')
          ..write('hasChords: $hasChords, ')
          ..write('body: $body, ')
          ..write('searchText: $searchText, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PublishedSongsDbInfoTable extends PublishedSongsDbInfo
    with TableInfo<$PublishedSongsDbInfoTable, PublishedSongsDbInfoRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PublishedSongsDbInfoTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
    'key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  @override
  late final GeneratedColumn<String> value = GeneratedColumn<String>(
    'value',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [key, value];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'published_songs_db_info';
  @override
  VerificationContext validateIntegrity(
    Insertable<PublishedSongsDbInfoRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('key')) {
      context.handle(
        _keyMeta,
        key.isAcceptableOrUnknown(data['key']!, _keyMeta),
      );
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('value')) {
      context.handle(
        _valueMeta,
        value.isAcceptableOrUnknown(data['value']!, _valueMeta),
      );
    } else if (isInserting) {
      context.missing(_valueMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {key};
  @override
  PublishedSongsDbInfoRow map(
    Map<String, dynamic> data, {
    String? tablePrefix,
  }) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PublishedSongsDbInfoRow(
      key:
          attachedDatabase.typeMapping.read(
            DriftSqlType.string,
            data['${effectivePrefix}key'],
          )!,
      value:
          attachedDatabase.typeMapping.read(
            DriftSqlType.string,
            data['${effectivePrefix}value'],
          )!,
    );
  }

  @override
  $PublishedSongsDbInfoTable createAlias(String alias) {
    return $PublishedSongsDbInfoTable(attachedDatabase, alias);
  }
}

class PublishedSongsDbInfoRow extends DataClass
    implements Insertable<PublishedSongsDbInfoRow> {
  final String key;
  final String value;
  const PublishedSongsDbInfoRow({required this.key, required this.value});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    map['value'] = Variable<String>(value);
    return map;
  }

  PublishedSongsDbInfoCompanion toCompanion(bool nullToAbsent) {
    return PublishedSongsDbInfoCompanion(key: Value(key), value: Value(value));
  }

  factory PublishedSongsDbInfoRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PublishedSongsDbInfoRow(
      key: serializer.fromJson<String>(json['key']),
      value: serializer.fromJson<String>(json['value']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'key': serializer.toJson<String>(key),
      'value': serializer.toJson<String>(value),
    };
  }

  PublishedSongsDbInfoRow copyWith({String? key, String? value}) =>
      PublishedSongsDbInfoRow(key: key ?? this.key, value: value ?? this.value);
  PublishedSongsDbInfoRow copyWithCompanion(
    PublishedSongsDbInfoCompanion data,
  ) {
    return PublishedSongsDbInfoRow(
      key: data.key.present ? data.key.value : this.key,
      value: data.value.present ? data.value.value : this.value,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PublishedSongsDbInfoRow(')
          ..write('key: $key, ')
          ..write('value: $value')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(key, value);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PublishedSongsDbInfoRow &&
          other.key == this.key &&
          other.value == this.value);
}

class PublishedSongsDbInfoCompanion
    extends UpdateCompanion<PublishedSongsDbInfoRow> {
  final Value<String> key;
  final Value<String> value;
  final Value<int> rowid;
  const PublishedSongsDbInfoCompanion({
    this.key = const Value.absent(),
    this.value = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PublishedSongsDbInfoCompanion.insert({
    required String key,
    required String value,
    this.rowid = const Value.absent(),
  }) : key = Value(key),
       value = Value(value);
  static Insertable<PublishedSongsDbInfoRow> custom({
    Expression<String>? key,
    Expression<String>? value,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (key != null) 'key': key,
      if (value != null) 'value': value,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PublishedSongsDbInfoCompanion copyWith({
    Value<String>? key,
    Value<String>? value,
    Value<int>? rowid,
  }) {
    return PublishedSongsDbInfoCompanion(
      key: key ?? this.key,
      value: value ?? this.value,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (key.present) {
      map['key'] = Variable<String>(key.value);
    }
    if (value.present) {
      map['value'] = Variable<String>(value.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PublishedSongsDbInfoCompanion(')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$PublishedSongsDb extends GeneratedDatabase {
  _$PublishedSongsDb(QueryExecutor e) : super(e);
  $PublishedSongsDbManager get managers => $PublishedSongsDbManager(this);
  late final $SongsTable songs = $SongsTable(this);
  late final $PublishedSongsDbInfoTable publishedSongsDbInfo =
      $PublishedSongsDbInfoTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    songs,
    publishedSongsDbInfo,
  ];
}

typedef $$SongsTableCreateCompanionBuilder =
    SongsCompanion Function({
      required String id,
      required SongPool pool,
      required int position,
      required String headerMap,
      required bool hasChords,
      required Uint8List body,
      required String searchText,
      Value<int> rowid,
    });
typedef $$SongsTableUpdateCompanionBuilder =
    SongsCompanion Function({
      Value<String> id,
      Value<SongPool> pool,
      Value<int> position,
      Value<String> headerMap,
      Value<bool> hasChords,
      Value<Uint8List> body,
      Value<String> searchText,
      Value<int> rowid,
    });

class $$SongsTableFilterComposer
    extends Composer<_$PublishedSongsDb, $SongsTable> {
  $$SongsTableFilterComposer({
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

  ColumnWithTypeConverterFilters<SongPool, SongPool, String> get pool =>
      $composableBuilder(
        column: $table.pool,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get headerMap => $composableBuilder(
    column: $table.headerMap,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get hasChords => $composableBuilder(
    column: $table.hasChords,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<Uint8List> get body => $composableBuilder(
    column: $table.body,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get searchText => $composableBuilder(
    column: $table.searchText,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SongsTableOrderingComposer
    extends Composer<_$PublishedSongsDb, $SongsTable> {
  $$SongsTableOrderingComposer({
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

  ColumnOrderings<String> get pool => $composableBuilder(
    column: $table.pool,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get headerMap => $composableBuilder(
    column: $table.headerMap,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get hasChords => $composableBuilder(
    column: $table.hasChords,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<Uint8List> get body => $composableBuilder(
    column: $table.body,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get searchText => $composableBuilder(
    column: $table.searchText,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SongsTableAnnotationComposer
    extends Composer<_$PublishedSongsDb, $SongsTable> {
  $$SongsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumnWithTypeConverter<SongPool, String> get pool =>
      $composableBuilder(column: $table.pool, builder: (column) => column);

  GeneratedColumn<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => column);

  GeneratedColumn<String> get headerMap =>
      $composableBuilder(column: $table.headerMap, builder: (column) => column);

  GeneratedColumn<bool> get hasChords =>
      $composableBuilder(column: $table.hasChords, builder: (column) => column);

  GeneratedColumn<Uint8List> get body =>
      $composableBuilder(column: $table.body, builder: (column) => column);

  GeneratedColumn<String> get searchText => $composableBuilder(
    column: $table.searchText,
    builder: (column) => column,
  );
}

class $$SongsTableTableManager
    extends
        RootTableManager<
          _$PublishedSongsDb,
          $SongsTable,
          SongRow,
          $$SongsTableFilterComposer,
          $$SongsTableOrderingComposer,
          $$SongsTableAnnotationComposer,
          $$SongsTableCreateCompanionBuilder,
          $$SongsTableUpdateCompanionBuilder,
          (SongRow, BaseReferences<_$PublishedSongsDb, $SongsTable, SongRow>),
          SongRow,
          PrefetchHooks Function()
        > {
  $$SongsTableTableManager(_$PublishedSongsDb db, $SongsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer:
              () => $$SongsTableFilterComposer($db: db, $table: table),
          createOrderingComposer:
              () => $$SongsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer:
              () => $$SongsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<SongPool> pool = const Value.absent(),
                Value<int> position = const Value.absent(),
                Value<String> headerMap = const Value.absent(),
                Value<bool> hasChords = const Value.absent(),
                Value<Uint8List> body = const Value.absent(),
                Value<String> searchText = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SongsCompanion(
                id: id,
                pool: pool,
                position: position,
                headerMap: headerMap,
                hasChords: hasChords,
                body: body,
                searchText: searchText,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required SongPool pool,
                required int position,
                required String headerMap,
                required bool hasChords,
                required Uint8List body,
                required String searchText,
                Value<int> rowid = const Value.absent(),
              }) => SongsCompanion.insert(
                id: id,
                pool: pool,
                position: position,
                headerMap: headerMap,
                hasChords: hasChords,
                body: body,
                searchText: searchText,
                rowid: rowid,
              ),
          withReferenceMapper:
              (p0) =>
                  p0
                      .map(
                        (e) => (
                          e.readTable<$SongsTable, SongRow>(table),
                          BaseReferences<
                            _$PublishedSongsDb,
                            $SongsTable,
                            SongRow
                          >(db, table, e),
                        ),
                      )
                      .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SongsTableProcessedTableManager =
    ProcessedTableManager<
      _$PublishedSongsDb,
      $SongsTable,
      SongRow,
      $$SongsTableFilterComposer,
      $$SongsTableOrderingComposer,
      $$SongsTableAnnotationComposer,
      $$SongsTableCreateCompanionBuilder,
      $$SongsTableUpdateCompanionBuilder,
      (SongRow, BaseReferences<_$PublishedSongsDb, $SongsTable, SongRow>),
      SongRow,
      PrefetchHooks Function()
    >;
typedef $$PublishedSongsDbInfoTableCreateCompanionBuilder =
    PublishedSongsDbInfoCompanion Function({
      required String key,
      required String value,
      Value<int> rowid,
    });
typedef $$PublishedSongsDbInfoTableUpdateCompanionBuilder =
    PublishedSongsDbInfoCompanion Function({
      Value<String> key,
      Value<String> value,
      Value<int> rowid,
    });

class $$PublishedSongsDbInfoTableFilterComposer
    extends Composer<_$PublishedSongsDb, $PublishedSongsDbInfoTable> {
  $$PublishedSongsDbInfoTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnFilters(column),
  );
}

class $$PublishedSongsDbInfoTableOrderingComposer
    extends Composer<_$PublishedSongsDb, $PublishedSongsDbInfoTable> {
  $$PublishedSongsDbInfoTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PublishedSongsDbInfoTableAnnotationComposer
    extends Composer<_$PublishedSongsDb, $PublishedSongsDbInfoTable> {
  $$PublishedSongsDbInfoTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => column);

  GeneratedColumn<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => column);
}

class $$PublishedSongsDbInfoTableTableManager
    extends
        RootTableManager<
          _$PublishedSongsDb,
          $PublishedSongsDbInfoTable,
          PublishedSongsDbInfoRow,
          $$PublishedSongsDbInfoTableFilterComposer,
          $$PublishedSongsDbInfoTableOrderingComposer,
          $$PublishedSongsDbInfoTableAnnotationComposer,
          $$PublishedSongsDbInfoTableCreateCompanionBuilder,
          $$PublishedSongsDbInfoTableUpdateCompanionBuilder,
          (
            PublishedSongsDbInfoRow,
            BaseReferences<
              _$PublishedSongsDb,
              $PublishedSongsDbInfoTable,
              PublishedSongsDbInfoRow
            >,
          ),
          PublishedSongsDbInfoRow,
          PrefetchHooks Function()
        > {
  $$PublishedSongsDbInfoTableTableManager(
    _$PublishedSongsDb db,
    $PublishedSongsDbInfoTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer:
              () => $$PublishedSongsDbInfoTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer:
              () => $$PublishedSongsDbInfoTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer:
              () => $$PublishedSongsDbInfoTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> key = const Value.absent(),
                Value<String> value = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PublishedSongsDbInfoCompanion(
                key: key,
                value: value,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String key,
                required String value,
                Value<int> rowid = const Value.absent(),
              }) => PublishedSongsDbInfoCompanion.insert(
                key: key,
                value: value,
                rowid: rowid,
              ),
          withReferenceMapper:
              (p0) =>
                  p0
                      .map(
                        (e) => (
                          e.readTable<
                            $PublishedSongsDbInfoTable,
                            PublishedSongsDbInfoRow
                          >(table),
                          BaseReferences<
                            _$PublishedSongsDb,
                            $PublishedSongsDbInfoTable,
                            PublishedSongsDbInfoRow
                          >(db, table, e),
                        ),
                      )
                      .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$PublishedSongsDbInfoTableProcessedTableManager =
    ProcessedTableManager<
      _$PublishedSongsDb,
      $PublishedSongsDbInfoTable,
      PublishedSongsDbInfoRow,
      $$PublishedSongsDbInfoTableFilterComposer,
      $$PublishedSongsDbInfoTableOrderingComposer,
      $$PublishedSongsDbInfoTableAnnotationComposer,
      $$PublishedSongsDbInfoTableCreateCompanionBuilder,
      $$PublishedSongsDbInfoTableUpdateCompanionBuilder,
      (
        PublishedSongsDbInfoRow,
        BaseReferences<
          _$PublishedSongsDb,
          $PublishedSongsDbInfoTable,
          PublishedSongsDbInfoRow
        >,
      ),
      PublishedSongsDbInfoRow,
      PrefetchHooks Function()
    >;

class $PublishedSongsDbManager {
  final _$PublishedSongsDb _db;
  $PublishedSongsDbManager(this._db);
  $$SongsTableTableManager get songs =>
      $$SongsTableTableManager(_db, _db.songs);
  $$PublishedSongsDbInfoTableTableManager get publishedSongsDbInfo =>
      $$PublishedSongsDbInfoTableTableManager(_db, _db.publishedSongsDbInfo);
}
