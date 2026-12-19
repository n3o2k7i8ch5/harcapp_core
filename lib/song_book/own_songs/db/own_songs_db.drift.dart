// dart format width=80
// ignore_for_file: type=lint
import 'package:drift/drift.dart' as i0;
import 'package:harcapp_core/song_book/db/songs_schema.drift.dart' as i1;
import 'package:harcapp_core/song_book/own_songs/db/own_songs_db.drift.dart'
    as i2;
import 'package:harcapp_core/song_book/db/songs_schema.dart' as i3;
import 'package:drift/src/runtime/api/runtime_api.dart' as i4;
import 'package:harcapp_core/song_book/own_songs/db/own_songs_db.dart' as i5;

typedef $$OwnSongJsonsTableCreateCompanionBuilder =
    i2.OwnSongJsonsCompanion Function({
      required String id,
      required String songJson,
      required bool broken,
      i0.Value<int> rowid,
    });
typedef $$OwnSongJsonsTableUpdateCompanionBuilder =
    i2.OwnSongJsonsCompanion Function({
      i0.Value<String> id,
      i0.Value<String> songJson,
      i0.Value<bool> broken,
      i0.Value<int> rowid,
    });

class $$OwnSongJsonsTableFilterComposer
    extends i0.Composer<i0.GeneratedDatabase, i2.$OwnSongJsonsTable> {
  $$OwnSongJsonsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  i0.ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => i0.ColumnFilters(column),
  );

  i0.ColumnFilters<String> get songJson => $composableBuilder(
    column: $table.songJson,
    builder: (column) => i0.ColumnFilters(column),
  );

  i0.ColumnFilters<bool> get broken => $composableBuilder(
    column: $table.broken,
    builder: (column) => i0.ColumnFilters(column),
  );
}

class $$OwnSongJsonsTableOrderingComposer
    extends i0.Composer<i0.GeneratedDatabase, i2.$OwnSongJsonsTable> {
  $$OwnSongJsonsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  i0.ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => i0.ColumnOrderings(column),
  );

  i0.ColumnOrderings<String> get songJson => $composableBuilder(
    column: $table.songJson,
    builder: (column) => i0.ColumnOrderings(column),
  );

  i0.ColumnOrderings<bool> get broken => $composableBuilder(
    column: $table.broken,
    builder: (column) => i0.ColumnOrderings(column),
  );
}

class $$OwnSongJsonsTableAnnotationComposer
    extends i0.Composer<i0.GeneratedDatabase, i2.$OwnSongJsonsTable> {
  $$OwnSongJsonsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  i0.GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  i0.GeneratedColumn<String> get songJson =>
      $composableBuilder(column: $table.songJson, builder: (column) => column);

  i0.GeneratedColumn<bool> get broken =>
      $composableBuilder(column: $table.broken, builder: (column) => column);
}

class $$OwnSongJsonsTableTableManager
    extends
        i0.RootTableManager<
          i0.GeneratedDatabase,
          i2.$OwnSongJsonsTable,
          i2.OwnSongJsonRow,
          i2.$$OwnSongJsonsTableFilterComposer,
          i2.$$OwnSongJsonsTableOrderingComposer,
          i2.$$OwnSongJsonsTableAnnotationComposer,
          $$OwnSongJsonsTableCreateCompanionBuilder,
          $$OwnSongJsonsTableUpdateCompanionBuilder,
          (
            i2.OwnSongJsonRow,
            i0.BaseReferences<
              i0.GeneratedDatabase,
              i2.$OwnSongJsonsTable,
              i2.OwnSongJsonRow
            >,
          ),
          i2.OwnSongJsonRow,
          i0.PrefetchHooks Function()
        > {
  $$OwnSongJsonsTableTableManager(
    i0.GeneratedDatabase db,
    i2.$OwnSongJsonsTable table,
  ) : super(
        i0.TableManagerState(
          db: db,
          table: table,
          createFilteringComposer:
              () =>
                  i2.$$OwnSongJsonsTableFilterComposer($db: db, $table: table),
          createOrderingComposer:
              () => i2.$$OwnSongJsonsTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer:
              () => i2.$$OwnSongJsonsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                i0.Value<String> id = const i0.Value.absent(),
                i0.Value<String> songJson = const i0.Value.absent(),
                i0.Value<bool> broken = const i0.Value.absent(),
                i0.Value<int> rowid = const i0.Value.absent(),
              }) => i2.OwnSongJsonsCompanion(
                id: id,
                songJson: songJson,
                broken: broken,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String songJson,
                required bool broken,
                i0.Value<int> rowid = const i0.Value.absent(),
              }) => i2.OwnSongJsonsCompanion.insert(
                id: id,
                songJson: songJson,
                broken: broken,
                rowid: rowid,
              ),
          withReferenceMapper:
              (p0) =>
                  p0
                      .map(
                        (e) => (
                          e.readTable<i2.$OwnSongJsonsTable, i2.OwnSongJsonRow>(
                            table,
                          ),
                          i0.BaseReferences<
                            i0.GeneratedDatabase,
                            i2.$OwnSongJsonsTable,
                            i2.OwnSongJsonRow
                          >(db, table, e),
                        ),
                      )
                      .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$OwnSongJsonsTableProcessedTableManager =
    i0.ProcessedTableManager<
      i0.GeneratedDatabase,
      i2.$OwnSongJsonsTable,
      i2.OwnSongJsonRow,
      i2.$$OwnSongJsonsTableFilterComposer,
      i2.$$OwnSongJsonsTableOrderingComposer,
      i2.$$OwnSongJsonsTableAnnotationComposer,
      $$OwnSongJsonsTableCreateCompanionBuilder,
      $$OwnSongJsonsTableUpdateCompanionBuilder,
      (
        i2.OwnSongJsonRow,
        i0.BaseReferences<
          i0.GeneratedDatabase,
          i2.$OwnSongJsonsTable,
          i2.OwnSongJsonRow
        >,
      ),
      i2.OwnSongJsonRow,
      i0.PrefetchHooks Function()
    >;

abstract class $OwnSongsDb extends i0.GeneratedDatabase {
  $OwnSongsDb(i0.QueryExecutor e) : super(e);
  $OwnSongsDbManager get managers => $OwnSongsDbManager(this);
  late final i1.$SongsTable songs = i1.$SongsTable(this);
  late final i1.$SongIndexTable songIndex = i1.$SongIndexTable(this);
  late final i1.$SongPartsTable songParts = i1.$SongPartsTable(this);
  late final i1.$SongContributorsTable songContributors = i1
      .$SongContributorsTable(this);
  late final i2.$OwnSongJsonsTable ownSongJsons = i2.$OwnSongJsonsTable(this);
  late final i1.$SongHeadersView songHeaders = i1.$SongHeadersView(this);
  late final i3.SongTables songTables = i3.SongTables(
    this as i4.GeneratedDatabase,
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
    ownSongJsons,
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
      ]);
}

class $OwnSongsDbManager {
  final $OwnSongsDb _db;
  $OwnSongsDbManager(this._db);
  i1.$$SongsTableTableManager get songs =>
      i1.$$SongsTableTableManager(_db, _db.songs);
  i1.$$SongIndexTableTableManager get songIndex =>
      i1.$$SongIndexTableTableManager(_db, _db.songIndex);
  i1.$$SongPartsTableTableManager get songParts =>
      i1.$$SongPartsTableTableManager(_db, _db.songParts);
  i1.$$SongContributorsTableTableManager get songContributors =>
      i1.$$SongContributorsTableTableManager(_db, _db.songContributors);
  i2.$$OwnSongJsonsTableTableManager get ownSongJsons =>
      i2.$$OwnSongJsonsTableTableManager(_db, _db.ownSongJsons);
}

class $OwnSongJsonsTable extends i5.OwnSongJsons
    with i0.TableInfo<$OwnSongJsonsTable, i2.OwnSongJsonRow> {
  @override
  final i0.GeneratedDatabase attachedDatabase;
  final String? _alias;
  $OwnSongJsonsTable(this.attachedDatabase, [this._alias]);
  static const i0.VerificationMeta _idMeta = const i0.VerificationMeta('id');
  @override
  late final i0.GeneratedColumn<String> id = i0.GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: i0.DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const i0.VerificationMeta _songJsonMeta = const i0.VerificationMeta(
    'songJson',
  );
  @override
  late final i0.GeneratedColumn<String> songJson = i0.GeneratedColumn<String>(
    'code',
    aliasedName,
    false,
    type: i0.DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const i0.VerificationMeta _brokenMeta = const i0.VerificationMeta(
    'broken',
  );
  @override
  late final i0.GeneratedColumn<bool> broken = i0.GeneratedColumn<bool>(
    'broken',
    aliasedName,
    false,
    type: i0.DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: i0.GeneratedColumn.constraintIsAlways(
      'CHECK ("broken" IN (0, 1))',
    ),
  );
  @override
  List<i0.GeneratedColumn> get $columns => [id, songJson, broken];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'own_song_codes';
  @override
  i0.VerificationContext validateIntegrity(
    i0.Insertable<i2.OwnSongJsonRow> instance, {
    bool isInserting = false,
  }) {
    final context = i0.VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('code')) {
      context.handle(
        _songJsonMeta,
        songJson.isAcceptableOrUnknown(data['code']!, _songJsonMeta),
      );
    } else if (isInserting) {
      context.missing(_songJsonMeta);
    }
    if (data.containsKey('broken')) {
      context.handle(
        _brokenMeta,
        broken.isAcceptableOrUnknown(data['broken']!, _brokenMeta),
      );
    } else if (isInserting) {
      context.missing(_brokenMeta);
    }
    return context;
  }

  @override
  Set<i0.GeneratedColumn> get $primaryKey => {id};
  @override
  i2.OwnSongJsonRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return i2.OwnSongJsonRow(
      id:
          attachedDatabase.typeMapping.read(
            i0.DriftSqlType.string,
            data['${effectivePrefix}id'],
          )!,
      songJson:
          attachedDatabase.typeMapping.read(
            i0.DriftSqlType.string,
            data['${effectivePrefix}code'],
          )!,
      broken:
          attachedDatabase.typeMapping.read(
            i0.DriftSqlType.bool,
            data['${effectivePrefix}broken'],
          )!,
    );
  }

  @override
  $OwnSongJsonsTable createAlias(String alias) {
    return $OwnSongJsonsTable(attachedDatabase, alias);
  }
}

class OwnSongJsonRow extends i0.DataClass
    implements i0.Insertable<i2.OwnSongJsonRow> {
  final String id;
  final String songJson;

  /// JSON-a nie da się odczytać ([ownSongFromJson]): piosenki nie ma
  /// w tabelach piosenek, ale JSON zostaje — może go odczytać nowsza apka.
  final bool broken;
  const OwnSongJsonRow({
    required this.id,
    required this.songJson,
    required this.broken,
  });
  @override
  Map<String, i0.Expression> toColumns(bool nullToAbsent) {
    final map = <String, i0.Expression>{};
    map['id'] = i0.Variable<String>(id);
    map['code'] = i0.Variable<String>(songJson);
    map['broken'] = i0.Variable<bool>(broken);
    return map;
  }

  i2.OwnSongJsonsCompanion toCompanion(bool nullToAbsent) {
    return i2.OwnSongJsonsCompanion(
      id: i0.Value(id),
      songJson: i0.Value(songJson),
      broken: i0.Value(broken),
    );
  }

  factory OwnSongJsonRow.fromJson(
    Map<String, dynamic> json, {
    i0.ValueSerializer? serializer,
  }) {
    serializer ??= i0.driftRuntimeOptions.defaultSerializer;
    return OwnSongJsonRow(
      id: serializer.fromJson<String>(json['id']),
      songJson: serializer.fromJson<String>(json['code']),
      broken: serializer.fromJson<bool>(json['broken']),
    );
  }
  @override
  Map<String, dynamic> toJson({i0.ValueSerializer? serializer}) {
    serializer ??= i0.driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'code': serializer.toJson<String>(songJson),
      'broken': serializer.toJson<bool>(broken),
    };
  }

  i2.OwnSongJsonRow copyWith({String? id, String? songJson, bool? broken}) =>
      i2.OwnSongJsonRow(
        id: id ?? this.id,
        songJson: songJson ?? this.songJson,
        broken: broken ?? this.broken,
      );
  OwnSongJsonRow copyWithCompanion(i2.OwnSongJsonsCompanion data) {
    return OwnSongJsonRow(
      id: data.id.present ? data.id.value : this.id,
      songJson: data.songJson.present ? data.songJson.value : this.songJson,
      broken: data.broken.present ? data.broken.value : this.broken,
    );
  }

  @override
  String toString() {
    return (StringBuffer('OwnSongJsonRow(')
          ..write('id: $id, ')
          ..write('songJson: $songJson, ')
          ..write('broken: $broken')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, songJson, broken);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is i2.OwnSongJsonRow &&
          other.id == this.id &&
          other.songJson == this.songJson &&
          other.broken == this.broken);
}

class OwnSongJsonsCompanion extends i0.UpdateCompanion<i2.OwnSongJsonRow> {
  final i0.Value<String> id;
  final i0.Value<String> songJson;
  final i0.Value<bool> broken;
  final i0.Value<int> rowid;
  const OwnSongJsonsCompanion({
    this.id = const i0.Value.absent(),
    this.songJson = const i0.Value.absent(),
    this.broken = const i0.Value.absent(),
    this.rowid = const i0.Value.absent(),
  });
  OwnSongJsonsCompanion.insert({
    required String id,
    required String songJson,
    required bool broken,
    this.rowid = const i0.Value.absent(),
  }) : id = i0.Value(id),
       songJson = i0.Value(songJson),
       broken = i0.Value(broken);
  static i0.Insertable<i2.OwnSongJsonRow> custom({
    i0.Expression<String>? id,
    i0.Expression<String>? songJson,
    i0.Expression<bool>? broken,
    i0.Expression<int>? rowid,
  }) {
    return i0.RawValuesInsertable({
      if (id != null) 'id': id,
      if (songJson != null) 'code': songJson,
      if (broken != null) 'broken': broken,
      if (rowid != null) 'rowid': rowid,
    });
  }

  i2.OwnSongJsonsCompanion copyWith({
    i0.Value<String>? id,
    i0.Value<String>? songJson,
    i0.Value<bool>? broken,
    i0.Value<int>? rowid,
  }) {
    return i2.OwnSongJsonsCompanion(
      id: id ?? this.id,
      songJson: songJson ?? this.songJson,
      broken: broken ?? this.broken,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, i0.Expression> toColumns(bool nullToAbsent) {
    final map = <String, i0.Expression>{};
    if (id.present) {
      map['id'] = i0.Variable<String>(id.value);
    }
    if (songJson.present) {
      map['code'] = i0.Variable<String>(songJson.value);
    }
    if (broken.present) {
      map['broken'] = i0.Variable<bool>(broken.value);
    }
    if (rowid.present) {
      map['rowid'] = i0.Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('OwnSongJsonsCompanion(')
          ..write('id: $id, ')
          ..write('songJson: $songJson, ')
          ..write('broken: $broken, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}
