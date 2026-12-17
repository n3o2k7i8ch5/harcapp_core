// dart format width=80
// ignore_for_file: type=lint
import 'package:drift/drift.dart' as i0;
import 'package:harcapp_core/song_book/songs_db/songs_schema.drift.dart' as i1;
import 'package:harcapp_core/song_book/own_songs/db/own_songs_db.drift.dart'
    as i2;
import 'package:harcapp_core/song_book/songs_db/songs_schema.dart' as i3;
import 'package:drift/src/runtime/api/runtime_api.dart' as i4;
import 'package:harcapp_core/song_book/own_songs/db/own_songs_db.dart' as i5;

typedef $$OwnSongCodesTableCreateCompanionBuilder =
    i2.OwnSongCodesCompanion Function({
      required String id,
      required String code,
      required bool broken,
      i0.Value<int> rowid,
    });
typedef $$OwnSongCodesTableUpdateCompanionBuilder =
    i2.OwnSongCodesCompanion Function({
      i0.Value<String> id,
      i0.Value<String> code,
      i0.Value<bool> broken,
      i0.Value<int> rowid,
    });

class $$OwnSongCodesTableFilterComposer
    extends i0.Composer<i0.GeneratedDatabase, i2.$OwnSongCodesTable> {
  $$OwnSongCodesTableFilterComposer({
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

  i0.ColumnFilters<String> get code => $composableBuilder(
    column: $table.code,
    builder: (column) => i0.ColumnFilters(column),
  );

  i0.ColumnFilters<bool> get broken => $composableBuilder(
    column: $table.broken,
    builder: (column) => i0.ColumnFilters(column),
  );
}

class $$OwnSongCodesTableOrderingComposer
    extends i0.Composer<i0.GeneratedDatabase, i2.$OwnSongCodesTable> {
  $$OwnSongCodesTableOrderingComposer({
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

  i0.ColumnOrderings<String> get code => $composableBuilder(
    column: $table.code,
    builder: (column) => i0.ColumnOrderings(column),
  );

  i0.ColumnOrderings<bool> get broken => $composableBuilder(
    column: $table.broken,
    builder: (column) => i0.ColumnOrderings(column),
  );
}

class $$OwnSongCodesTableAnnotationComposer
    extends i0.Composer<i0.GeneratedDatabase, i2.$OwnSongCodesTable> {
  $$OwnSongCodesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  i0.GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  i0.GeneratedColumn<String> get code =>
      $composableBuilder(column: $table.code, builder: (column) => column);

  i0.GeneratedColumn<bool> get broken =>
      $composableBuilder(column: $table.broken, builder: (column) => column);
}

class $$OwnSongCodesTableTableManager
    extends
        i0.RootTableManager<
          i0.GeneratedDatabase,
          i2.$OwnSongCodesTable,
          i2.OwnSongCodeRow,
          i2.$$OwnSongCodesTableFilterComposer,
          i2.$$OwnSongCodesTableOrderingComposer,
          i2.$$OwnSongCodesTableAnnotationComposer,
          $$OwnSongCodesTableCreateCompanionBuilder,
          $$OwnSongCodesTableUpdateCompanionBuilder,
          (
            i2.OwnSongCodeRow,
            i0.BaseReferences<
              i0.GeneratedDatabase,
              i2.$OwnSongCodesTable,
              i2.OwnSongCodeRow
            >,
          ),
          i2.OwnSongCodeRow,
          i0.PrefetchHooks Function()
        > {
  $$OwnSongCodesTableTableManager(
    i0.GeneratedDatabase db,
    i2.$OwnSongCodesTable table,
  ) : super(
        i0.TableManagerState(
          db: db,
          table: table,
          createFilteringComposer:
              () =>
                  i2.$$OwnSongCodesTableFilterComposer($db: db, $table: table),
          createOrderingComposer:
              () => i2.$$OwnSongCodesTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer:
              () => i2.$$OwnSongCodesTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                i0.Value<String> id = const i0.Value.absent(),
                i0.Value<String> code = const i0.Value.absent(),
                i0.Value<bool> broken = const i0.Value.absent(),
                i0.Value<int> rowid = const i0.Value.absent(),
              }) => i2.OwnSongCodesCompanion(
                id: id,
                code: code,
                broken: broken,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String code,
                required bool broken,
                i0.Value<int> rowid = const i0.Value.absent(),
              }) => i2.OwnSongCodesCompanion.insert(
                id: id,
                code: code,
                broken: broken,
                rowid: rowid,
              ),
          withReferenceMapper:
              (p0) =>
                  p0
                      .map(
                        (e) => (
                          e.readTable<i2.$OwnSongCodesTable, i2.OwnSongCodeRow>(
                            table,
                          ),
                          i0.BaseReferences<
                            i0.GeneratedDatabase,
                            i2.$OwnSongCodesTable,
                            i2.OwnSongCodeRow
                          >(db, table, e),
                        ),
                      )
                      .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$OwnSongCodesTableProcessedTableManager =
    i0.ProcessedTableManager<
      i0.GeneratedDatabase,
      i2.$OwnSongCodesTable,
      i2.OwnSongCodeRow,
      i2.$$OwnSongCodesTableFilterComposer,
      i2.$$OwnSongCodesTableOrderingComposer,
      i2.$$OwnSongCodesTableAnnotationComposer,
      $$OwnSongCodesTableCreateCompanionBuilder,
      $$OwnSongCodesTableUpdateCompanionBuilder,
      (
        i2.OwnSongCodeRow,
        i0.BaseReferences<
          i0.GeneratedDatabase,
          i2.$OwnSongCodesTable,
          i2.OwnSongCodeRow
        >,
      ),
      i2.OwnSongCodeRow,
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
  late final i2.$OwnSongCodesTable ownSongCodes = i2.$OwnSongCodesTable(this);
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
    ownSongCodes,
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
  i2.$$OwnSongCodesTableTableManager get ownSongCodes =>
      i2.$$OwnSongCodesTableTableManager(_db, _db.ownSongCodes);
}

class $OwnSongCodesTable extends i5.OwnSongCodes
    with i0.TableInfo<$OwnSongCodesTable, i2.OwnSongCodeRow> {
  @override
  final i0.GeneratedDatabase attachedDatabase;
  final String? _alias;
  $OwnSongCodesTable(this.attachedDatabase, [this._alias]);
  static const i0.VerificationMeta _idMeta = const i0.VerificationMeta('id');
  @override
  late final i0.GeneratedColumn<String> id = i0.GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: i0.DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const i0.VerificationMeta _codeMeta = const i0.VerificationMeta(
    'code',
  );
  @override
  late final i0.GeneratedColumn<String> code = i0.GeneratedColumn<String>(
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
  List<i0.GeneratedColumn> get $columns => [id, code, broken];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'own_song_codes';
  @override
  i0.VerificationContext validateIntegrity(
    i0.Insertable<i2.OwnSongCodeRow> instance, {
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
        _codeMeta,
        code.isAcceptableOrUnknown(data['code']!, _codeMeta),
      );
    } else if (isInserting) {
      context.missing(_codeMeta);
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
  i2.OwnSongCodeRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return i2.OwnSongCodeRow(
      id:
          attachedDatabase.typeMapping.read(
            i0.DriftSqlType.string,
            data['${effectivePrefix}id'],
          )!,
      code:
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
  $OwnSongCodesTable createAlias(String alias) {
    return $OwnSongCodesTable(attachedDatabase, alias);
  }
}

class OwnSongCodeRow extends i0.DataClass
    implements i0.Insertable<i2.OwnSongCodeRow> {
  final String id;
  final String code;

  /// Kodu nie da się odczytać ([ownSongFromCode]): piosenki nie ma
  /// w tabelach piosenek, ale kod zostaje — może go odczytać nowsza apka.
  final bool broken;
  const OwnSongCodeRow({
    required this.id,
    required this.code,
    required this.broken,
  });
  @override
  Map<String, i0.Expression> toColumns(bool nullToAbsent) {
    final map = <String, i0.Expression>{};
    map['id'] = i0.Variable<String>(id);
    map['code'] = i0.Variable<String>(code);
    map['broken'] = i0.Variable<bool>(broken);
    return map;
  }

  i2.OwnSongCodesCompanion toCompanion(bool nullToAbsent) {
    return i2.OwnSongCodesCompanion(
      id: i0.Value(id),
      code: i0.Value(code),
      broken: i0.Value(broken),
    );
  }

  factory OwnSongCodeRow.fromJson(
    Map<String, dynamic> json, {
    i0.ValueSerializer? serializer,
  }) {
    serializer ??= i0.driftRuntimeOptions.defaultSerializer;
    return OwnSongCodeRow(
      id: serializer.fromJson<String>(json['id']),
      code: serializer.fromJson<String>(json['code']),
      broken: serializer.fromJson<bool>(json['broken']),
    );
  }
  @override
  Map<String, dynamic> toJson({i0.ValueSerializer? serializer}) {
    serializer ??= i0.driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'code': serializer.toJson<String>(code),
      'broken': serializer.toJson<bool>(broken),
    };
  }

  i2.OwnSongCodeRow copyWith({String? id, String? code, bool? broken}) =>
      i2.OwnSongCodeRow(
        id: id ?? this.id,
        code: code ?? this.code,
        broken: broken ?? this.broken,
      );
  OwnSongCodeRow copyWithCompanion(i2.OwnSongCodesCompanion data) {
    return OwnSongCodeRow(
      id: data.id.present ? data.id.value : this.id,
      code: data.code.present ? data.code.value : this.code,
      broken: data.broken.present ? data.broken.value : this.broken,
    );
  }

  @override
  String toString() {
    return (StringBuffer('OwnSongCodeRow(')
          ..write('id: $id, ')
          ..write('code: $code, ')
          ..write('broken: $broken')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, code, broken);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is i2.OwnSongCodeRow &&
          other.id == this.id &&
          other.code == this.code &&
          other.broken == this.broken);
}

class OwnSongCodesCompanion extends i0.UpdateCompanion<i2.OwnSongCodeRow> {
  final i0.Value<String> id;
  final i0.Value<String> code;
  final i0.Value<bool> broken;
  final i0.Value<int> rowid;
  const OwnSongCodesCompanion({
    this.id = const i0.Value.absent(),
    this.code = const i0.Value.absent(),
    this.broken = const i0.Value.absent(),
    this.rowid = const i0.Value.absent(),
  });
  OwnSongCodesCompanion.insert({
    required String id,
    required String code,
    required bool broken,
    this.rowid = const i0.Value.absent(),
  }) : id = i0.Value(id),
       code = i0.Value(code),
       broken = i0.Value(broken);
  static i0.Insertable<i2.OwnSongCodeRow> custom({
    i0.Expression<String>? id,
    i0.Expression<String>? code,
    i0.Expression<bool>? broken,
    i0.Expression<int>? rowid,
  }) {
    return i0.RawValuesInsertable({
      if (id != null) 'id': id,
      if (code != null) 'code': code,
      if (broken != null) 'broken': broken,
      if (rowid != null) 'rowid': rowid,
    });
  }

  i2.OwnSongCodesCompanion copyWith({
    i0.Value<String>? id,
    i0.Value<String>? code,
    i0.Value<bool>? broken,
    i0.Value<int>? rowid,
  }) {
    return i2.OwnSongCodesCompanion(
      id: id ?? this.id,
      code: code ?? this.code,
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
    if (code.present) {
      map['code'] = i0.Variable<String>(code.value);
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
    return (StringBuffer('OwnSongCodesCompanion(')
          ..write('id: $id, ')
          ..write('code: $code, ')
          ..write('broken: $broken, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}
