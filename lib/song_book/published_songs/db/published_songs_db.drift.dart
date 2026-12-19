// dart format width=80
// ignore_for_file: type=lint
import 'package:drift/drift.dart' as i0;
import 'package:harcapp_core/song_book/db/songs_schema.drift.dart' as i1;
import 'package:harcapp_core/song_book/published_songs/db/song_formats.drift.dart'
    as i2;
import 'package:harcapp_core/song_book/published_songs/db/published_songs_db.drift.dart'
    as i3;
import 'package:harcapp_core/song_book/db/songs_schema.dart' as i4;
import 'package:drift/src/runtime/api/runtime_api.dart' as i5;
import 'package:harcapp_core/song_book/published_songs/db/published_songs_db.dart'
    as i6;

typedef $$PublishedSongsDbInfoTableCreateCompanionBuilder =
    i3.PublishedSongsDbInfoCompanion Function({
      required String key,
      required String value,
      i0.Value<int> rowid,
    });
typedef $$PublishedSongsDbInfoTableUpdateCompanionBuilder =
    i3.PublishedSongsDbInfoCompanion Function({
      i0.Value<String> key,
      i0.Value<String> value,
      i0.Value<int> rowid,
    });

class $$PublishedSongsDbInfoTableFilterComposer
    extends i0.Composer<i0.GeneratedDatabase, i3.$PublishedSongsDbInfoTable> {
  $$PublishedSongsDbInfoTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  i0.ColumnFilters<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => i0.ColumnFilters(column),
  );

  i0.ColumnFilters<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => i0.ColumnFilters(column),
  );
}

class $$PublishedSongsDbInfoTableOrderingComposer
    extends i0.Composer<i0.GeneratedDatabase, i3.$PublishedSongsDbInfoTable> {
  $$PublishedSongsDbInfoTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  i0.ColumnOrderings<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => i0.ColumnOrderings(column),
  );

  i0.ColumnOrderings<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => i0.ColumnOrderings(column),
  );
}

class $$PublishedSongsDbInfoTableAnnotationComposer
    extends i0.Composer<i0.GeneratedDatabase, i3.$PublishedSongsDbInfoTable> {
  $$PublishedSongsDbInfoTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  i0.GeneratedColumn<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => column);

  i0.GeneratedColumn<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => column);
}

class $$PublishedSongsDbInfoTableTableManager
    extends
        i0.RootTableManager<
          i0.GeneratedDatabase,
          i3.$PublishedSongsDbInfoTable,
          i3.PublishedSongsDbInfoRow,
          i3.$$PublishedSongsDbInfoTableFilterComposer,
          i3.$$PublishedSongsDbInfoTableOrderingComposer,
          i3.$$PublishedSongsDbInfoTableAnnotationComposer,
          $$PublishedSongsDbInfoTableCreateCompanionBuilder,
          $$PublishedSongsDbInfoTableUpdateCompanionBuilder,
          (
            i3.PublishedSongsDbInfoRow,
            i0.BaseReferences<
              i0.GeneratedDatabase,
              i3.$PublishedSongsDbInfoTable,
              i3.PublishedSongsDbInfoRow
            >,
          ),
          i3.PublishedSongsDbInfoRow,
          i0.PrefetchHooks Function()
        > {
  $$PublishedSongsDbInfoTableTableManager(
    i0.GeneratedDatabase db,
    i3.$PublishedSongsDbInfoTable table,
  ) : super(
        i0.TableManagerState(
          db: db,
          table: table,
          createFilteringComposer:
              () => i3.$$PublishedSongsDbInfoTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer:
              () => i3.$$PublishedSongsDbInfoTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer:
              () => i3.$$PublishedSongsDbInfoTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                i0.Value<String> key = const i0.Value.absent(),
                i0.Value<String> value = const i0.Value.absent(),
                i0.Value<int> rowid = const i0.Value.absent(),
              }) => i3.PublishedSongsDbInfoCompanion(
                key: key,
                value: value,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String key,
                required String value,
                i0.Value<int> rowid = const i0.Value.absent(),
              }) => i3.PublishedSongsDbInfoCompanion.insert(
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
                            i3.$PublishedSongsDbInfoTable,
                            i3.PublishedSongsDbInfoRow
                          >(table),
                          i0.BaseReferences<
                            i0.GeneratedDatabase,
                            i3.$PublishedSongsDbInfoTable,
                            i3.PublishedSongsDbInfoRow
                          >(db, table, e),
                        ),
                      )
                      .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$PublishedSongsDbInfoTableProcessedTableManager =
    i0.ProcessedTableManager<
      i0.GeneratedDatabase,
      i3.$PublishedSongsDbInfoTable,
      i3.PublishedSongsDbInfoRow,
      i3.$$PublishedSongsDbInfoTableFilterComposer,
      i3.$$PublishedSongsDbInfoTableOrderingComposer,
      i3.$$PublishedSongsDbInfoTableAnnotationComposer,
      $$PublishedSongsDbInfoTableCreateCompanionBuilder,
      $$PublishedSongsDbInfoTableUpdateCompanionBuilder,
      (
        i3.PublishedSongsDbInfoRow,
        i0.BaseReferences<
          i0.GeneratedDatabase,
          i3.$PublishedSongsDbInfoTable,
          i3.PublishedSongsDbInfoRow
        >,
      ),
      i3.PublishedSongsDbInfoRow,
      i0.PrefetchHooks Function()
    >;

abstract class $PublishedSongsDb extends i0.GeneratedDatabase {
  $PublishedSongsDb(i0.QueryExecutor e) : super(e);
  $PublishedSongsDbManager get managers => $PublishedSongsDbManager(this);
  late final i1.$SongsTable songs = i1.$SongsTable(this);
  late final i1.$SongIndexTable songIndex = i1.$SongIndexTable(this);
  late final i1.$SongPartsTable songParts = i1.$SongPartsTable(this);
  late final i1.$SongContributorsTable songContributors = i1
      .$SongContributorsTable(this);
  late final i2.$SongFormatsTable songFormats = i2.$SongFormatsTable(this);
  late final i3.$PublishedSongsDbInfoTable publishedSongsDbInfo = i3
      .$PublishedSongsDbInfoTable(this);
  late final i1.$SongHeadersView songHeaders = i1.$SongHeadersView(this);
  late final i4.SongTables songTables = i4.SongTables(
    this as i5.GeneratedDatabase,
  );
  @override
  Iterable<i0.TableInfo<i0.Table, Object?>> get allTables =>
      allSchemaEntities.whereType<i0.TableInfo<i0.Table, Object?>>();
  @override
  List<i0.DatabaseSchemaEntity> get allSchemaEntities => [
    songs,
    songIndex,
    songParts,
    songContributors,
    songFormats,
    publishedSongsDbInfo,
    songHeaders,
  ];
  @override
  i0.StreamQueryUpdateRules get streamUpdateRules =>
      const i0.StreamQueryUpdateRules([
        i0.WritePropagation(
          on: i0.TableUpdateQuery.onTableName(
            'songs',
            limitUpdateKind: i0.UpdateKind.delete,
          ),
          result: [i0.TableUpdate('song_index', kind: i0.UpdateKind.delete)],
        ),
        i0.WritePropagation(
          on: i0.TableUpdateQuery.onTableName(
            'songs',
            limitUpdateKind: i0.UpdateKind.delete,
          ),
          result: [i0.TableUpdate('song_parts', kind: i0.UpdateKind.delete)],
        ),
        i0.WritePropagation(
          on: i0.TableUpdateQuery.onTableName(
            'songs',
            limitUpdateKind: i0.UpdateKind.delete,
          ),
          result: [
            i0.TableUpdate('song_contributors', kind: i0.UpdateKind.delete),
          ],
        ),
        i0.WritePropagation(
          on: i0.TableUpdateQuery.onTableName(
            'songs',
            limitUpdateKind: i0.UpdateKind.delete,
          ),
          result: [i0.TableUpdate('song_formats', kind: i0.UpdateKind.delete)],
        ),
      ]);
}

class $PublishedSongsDbManager {
  final $PublishedSongsDb _db;
  $PublishedSongsDbManager(this._db);
  i1.$$SongsTableTableManager get songs =>
      i1.$$SongsTableTableManager(_db, _db.songs);
  i1.$$SongIndexTableTableManager get songIndex =>
      i1.$$SongIndexTableTableManager(_db, _db.songIndex);
  i1.$$SongPartsTableTableManager get songParts =>
      i1.$$SongPartsTableTableManager(_db, _db.songParts);
  i1.$$SongContributorsTableTableManager get songContributors =>
      i1.$$SongContributorsTableTableManager(_db, _db.songContributors);
  i2.$$SongFormatsTableTableManager get songFormats =>
      i2.$$SongFormatsTableTableManager(_db, _db.songFormats);
  i3.$$PublishedSongsDbInfoTableTableManager get publishedSongsDbInfo =>
      i3.$$PublishedSongsDbInfoTableTableManager(_db, _db.publishedSongsDbInfo);
}

class $PublishedSongsDbInfoTable extends i6.PublishedSongsDbInfo
    with i0.TableInfo<$PublishedSongsDbInfoTable, i3.PublishedSongsDbInfoRow> {
  @override
  final i0.GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PublishedSongsDbInfoTable(this.attachedDatabase, [this._alias]);
  static const i0.VerificationMeta _keyMeta = const i0.VerificationMeta('key');
  @override
  late final i0.GeneratedColumn<String> key = i0.GeneratedColumn<String>(
    'key',
    aliasedName,
    false,
    type: i0.DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const i0.VerificationMeta _valueMeta = const i0.VerificationMeta(
    'value',
  );
  @override
  late final i0.GeneratedColumn<String> value = i0.GeneratedColumn<String>(
    'value',
    aliasedName,
    false,
    type: i0.DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<i0.GeneratedColumn> get $columns => [key, value];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'published_songs_db_info';
  @override
  i0.VerificationContext validateIntegrity(
    i0.Insertable<i3.PublishedSongsDbInfoRow> instance, {
    bool isInserting = false,
  }) {
    final context = i0.VerificationContext();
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
  Set<i0.GeneratedColumn> get $primaryKey => {key};
  @override
  i3.PublishedSongsDbInfoRow map(
    Map<String, dynamic> data, {
    String? tablePrefix,
  }) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return i3.PublishedSongsDbInfoRow(
      key:
          attachedDatabase.typeMapping.read(
            i0.DriftSqlType.string,
            data['${effectivePrefix}key'],
          )!,
      value:
          attachedDatabase.typeMapping.read(
            i0.DriftSqlType.string,
            data['${effectivePrefix}value'],
          )!,
    );
  }

  @override
  $PublishedSongsDbInfoTable createAlias(String alias) {
    return $PublishedSongsDbInfoTable(attachedDatabase, alias);
  }
}

class PublishedSongsDbInfoRow extends i0.DataClass
    implements i0.Insertable<i3.PublishedSongsDbInfoRow> {
  final String key;
  final String value;
  const PublishedSongsDbInfoRow({required this.key, required this.value});
  @override
  Map<String, i0.Expression> toColumns(bool nullToAbsent) {
    final map = <String, i0.Expression>{};
    map['key'] = i0.Variable<String>(key);
    map['value'] = i0.Variable<String>(value);
    return map;
  }

  i3.PublishedSongsDbInfoCompanion toCompanion(bool nullToAbsent) {
    return i3.PublishedSongsDbInfoCompanion(
      key: i0.Value(key),
      value: i0.Value(value),
    );
  }

  factory PublishedSongsDbInfoRow.fromJson(
    Map<String, dynamic> json, {
    i0.ValueSerializer? serializer,
  }) {
    serializer ??= i0.driftRuntimeOptions.defaultSerializer;
    return PublishedSongsDbInfoRow(
      key: serializer.fromJson<String>(json['key']),
      value: serializer.fromJson<String>(json['value']),
    );
  }
  @override
  Map<String, dynamic> toJson({i0.ValueSerializer? serializer}) {
    serializer ??= i0.driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'key': serializer.toJson<String>(key),
      'value': serializer.toJson<String>(value),
    };
  }

  i3.PublishedSongsDbInfoRow copyWith({String? key, String? value}) =>
      i3.PublishedSongsDbInfoRow(
        key: key ?? this.key,
        value: value ?? this.value,
      );
  PublishedSongsDbInfoRow copyWithCompanion(
    i3.PublishedSongsDbInfoCompanion data,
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
      (other is i3.PublishedSongsDbInfoRow &&
          other.key == this.key &&
          other.value == this.value);
}

class PublishedSongsDbInfoCompanion
    extends i0.UpdateCompanion<i3.PublishedSongsDbInfoRow> {
  final i0.Value<String> key;
  final i0.Value<String> value;
  final i0.Value<int> rowid;
  const PublishedSongsDbInfoCompanion({
    this.key = const i0.Value.absent(),
    this.value = const i0.Value.absent(),
    this.rowid = const i0.Value.absent(),
  });
  PublishedSongsDbInfoCompanion.insert({
    required String key,
    required String value,
    this.rowid = const i0.Value.absent(),
  }) : key = i0.Value(key),
       value = i0.Value(value);
  static i0.Insertable<i3.PublishedSongsDbInfoRow> custom({
    i0.Expression<String>? key,
    i0.Expression<String>? value,
    i0.Expression<int>? rowid,
  }) {
    return i0.RawValuesInsertable({
      if (key != null) 'key': key,
      if (value != null) 'value': value,
      if (rowid != null) 'rowid': rowid,
    });
  }

  i3.PublishedSongsDbInfoCompanion copyWith({
    i0.Value<String>? key,
    i0.Value<String>? value,
    i0.Value<int>? rowid,
  }) {
    return i3.PublishedSongsDbInfoCompanion(
      key: key ?? this.key,
      value: value ?? this.value,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, i0.Expression> toColumns(bool nullToAbsent) {
    final map = <String, i0.Expression>{};
    if (key.present) {
      map['key'] = i0.Variable<String>(key.value);
    }
    if (value.present) {
      map['value'] = i0.Variable<String>(value.value);
    }
    if (rowid.present) {
      map['rowid'] = i0.Variable<int>(rowid.value);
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
