// dart format width=80
// ignore_for_file: type=lint
import 'package:drift/drift.dart' as i0;
import 'package:harcapp_core/song_book/published_songs/db/song_formats.drift.dart'
    as i1;
import 'package:harcapp_core/song_book/published_songs/db/song_formats.dart'
    as i2;
import 'package:harcapp_core/song_book/db/songs_schema.drift.dart' as i3;
import 'package:drift/internal/modular.dart' as i4;

typedef $$SongFormatsTableCreateCompanionBuilder =
    i1.SongFormatsCompanion Function({
      required String songId,
      required String name,
      required int version,
    });
typedef $$SongFormatsTableUpdateCompanionBuilder =
    i1.SongFormatsCompanion Function({
      i0.Value<String> songId,
      i0.Value<String> name,
      i0.Value<int> version,
    });

final class $$SongFormatsTableReferences
    extends
        i0.BaseReferences<
          i0.GeneratedDatabase,
          i1.$SongFormatsTable,
          i1.SongFormatRow
        > {
  $$SongFormatsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static i3.$SongsTable _songIdTable(i0.GeneratedDatabase db) =>
      i4.ReadDatabaseContainer(db)
          .resultSet<i3.$SongsTable>('songs')
          .createAlias('song_formats__song_id__songs__id');

  i3.$$SongsTableProcessedTableManager get songId {
    final $_column = $_itemColumn<String>('song_id')!;

    final manager = i3
        .$$SongsTableTableManager(
          $_db,
          i4.ReadDatabaseContainer($_db).resultSet<i3.$SongsTable>('songs'),
        )
        .filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_songIdTable($_db));
    if (item == null) return manager;
    return i0.ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$SongFormatsTableFilterComposer
    extends i0.Composer<i0.GeneratedDatabase, i1.$SongFormatsTable> {
  $$SongFormatsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  i0.ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => i0.ColumnFilters(column),
  );

  i0.ColumnFilters<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => i0.ColumnFilters(column),
  );

  i3.$$SongsTableFilterComposer get songId {
    final i3.$$SongsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.songId,
      referencedTable: i4.ReadDatabaseContainer(
        $db,
      ).resultSet<i3.$SongsTable>('songs'),
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => i3.$$SongsTableFilterComposer(
            $db: $db,
            $table: i4.ReadDatabaseContainer(
              $db,
            ).resultSet<i3.$SongsTable>('songs'),
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SongFormatsTableOrderingComposer
    extends i0.Composer<i0.GeneratedDatabase, i1.$SongFormatsTable> {
  $$SongFormatsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  i0.ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => i0.ColumnOrderings(column),
  );

  i0.ColumnOrderings<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => i0.ColumnOrderings(column),
  );

  i3.$$SongsTableOrderingComposer get songId {
    final i3.$$SongsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.songId,
      referencedTable: i4.ReadDatabaseContainer(
        $db,
      ).resultSet<i3.$SongsTable>('songs'),
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => i3.$$SongsTableOrderingComposer(
            $db: $db,
            $table: i4.ReadDatabaseContainer(
              $db,
            ).resultSet<i3.$SongsTable>('songs'),
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SongFormatsTableAnnotationComposer
    extends i0.Composer<i0.GeneratedDatabase, i1.$SongFormatsTable> {
  $$SongFormatsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  i0.GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  i0.GeneratedColumn<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => column);

  i3.$$SongsTableAnnotationComposer get songId {
    final i3.$$SongsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.songId,
      referencedTable: i4.ReadDatabaseContainer(
        $db,
      ).resultSet<i3.$SongsTable>('songs'),
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => i3.$$SongsTableAnnotationComposer(
            $db: $db,
            $table: i4.ReadDatabaseContainer(
              $db,
            ).resultSet<i3.$SongsTable>('songs'),
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SongFormatsTableTableManager
    extends
        i0.RootTableManager<
          i0.GeneratedDatabase,
          i1.$SongFormatsTable,
          i1.SongFormatRow,
          i1.$$SongFormatsTableFilterComposer,
          i1.$$SongFormatsTableOrderingComposer,
          i1.$$SongFormatsTableAnnotationComposer,
          $$SongFormatsTableCreateCompanionBuilder,
          $$SongFormatsTableUpdateCompanionBuilder,
          (i1.SongFormatRow, i1.$$SongFormatsTableReferences),
          i1.SongFormatRow,
          i0.PrefetchHooks Function({bool songId})
        > {
  $$SongFormatsTableTableManager(
    i0.GeneratedDatabase db,
    i1.$SongFormatsTable table,
  ) : super(
        i0.TableManagerState(
          db: db,
          table: table,
          createFilteringComposer:
              () => i1.$$SongFormatsTableFilterComposer($db: db, $table: table),
          createOrderingComposer:
              () =>
                  i1.$$SongFormatsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer:
              () => i1.$$SongFormatsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                i0.Value<String> songId = const i0.Value.absent(),
                i0.Value<String> name = const i0.Value.absent(),
                i0.Value<int> version = const i0.Value.absent(),
              }) => i1.SongFormatsCompanion(
                songId: songId,
                name: name,
                version: version,
              ),
          createCompanionCallback:
              ({
                required String songId,
                required String name,
                required int version,
              }) => i1.SongFormatsCompanion.insert(
                songId: songId,
                name: name,
                version: version,
              ),
          withReferenceMapper:
              (p0) =>
                  p0
                      .map(
                        (e) => (
                          e.readTable<i1.$SongFormatsTable, i1.SongFormatRow>(
                            table,
                          ),
                          i1.$$SongFormatsTableReferences(db, table, e),
                        ),
                      )
                      .toList(),
          prefetchHooksCallback: ({songId = false}) {
            return i0.PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins: <
                T extends i0.TableManagerState<
                  dynamic,
                  dynamic,
                  dynamic,
                  dynamic,
                  dynamic,
                  dynamic,
                  dynamic,
                  dynamic,
                  dynamic,
                  dynamic,
                  dynamic
                >
              >(state) {
                if (songId) {
                  state =
                      state.withJoin(
                            currentTable: table,
                            currentColumn: table.songId,
                            referencedTable: i1.$$SongFormatsTableReferences
                                ._songIdTable(db),
                            referencedColumn:
                                i1.$$SongFormatsTableReferences
                                    ._songIdTable(db)
                                    .id,
                          )
                          as T;
                }

                return state;
              },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$SongFormatsTableProcessedTableManager =
    i0.ProcessedTableManager<
      i0.GeneratedDatabase,
      i1.$SongFormatsTable,
      i1.SongFormatRow,
      i1.$$SongFormatsTableFilterComposer,
      i1.$$SongFormatsTableOrderingComposer,
      i1.$$SongFormatsTableAnnotationComposer,
      $$SongFormatsTableCreateCompanionBuilder,
      $$SongFormatsTableUpdateCompanionBuilder,
      (i1.SongFormatRow, i1.$$SongFormatsTableReferences),
      i1.SongFormatRow,
      i0.PrefetchHooks Function({bool songId})
    >;

class $SongFormatsTable extends i2.SongFormats
    with i0.TableInfo<$SongFormatsTable, i1.SongFormatRow> {
  @override
  final i0.GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SongFormatsTable(this.attachedDatabase, [this._alias]);
  static const i0.VerificationMeta _songIdMeta = const i0.VerificationMeta(
    'songId',
  );
  @override
  late final i0.GeneratedColumn<String> songId = i0.GeneratedColumn<String>(
    'song_id',
    aliasedName,
    false,
    type: i0.DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: i0.GeneratedColumn.constraintIsAlways(
      'REFERENCES songs (id) ON DELETE CASCADE',
    ),
  );
  static const i0.VerificationMeta _nameMeta = const i0.VerificationMeta(
    'name',
  );
  @override
  late final i0.GeneratedColumn<String> name = i0.GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: i0.DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const i0.VerificationMeta _versionMeta = const i0.VerificationMeta(
    'version',
  );
  @override
  late final i0.GeneratedColumn<int> version = i0.GeneratedColumn<int>(
    'version',
    aliasedName,
    false,
    type: i0.DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<i0.GeneratedColumn> get $columns => [songId, name, version];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'song_formats';
  @override
  i0.VerificationContext validateIntegrity(
    i0.Insertable<i1.SongFormatRow> instance, {
    bool isInserting = false,
  }) {
    final context = i0.VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('song_id')) {
      context.handle(
        _songIdMeta,
        songId.isAcceptableOrUnknown(data['song_id']!, _songIdMeta),
      );
    } else if (isInserting) {
      context.missing(_songIdMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('version')) {
      context.handle(
        _versionMeta,
        version.isAcceptableOrUnknown(data['version']!, _versionMeta),
      );
    } else if (isInserting) {
      context.missing(_versionMeta);
    }
    return context;
  }

  @override
  Set<i0.GeneratedColumn> get $primaryKey => {songId};
  @override
  i1.SongFormatRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return i1.SongFormatRow(
      songId:
          attachedDatabase.typeMapping.read(
            i0.DriftSqlType.string,
            data['${effectivePrefix}song_id'],
          )!,
      name:
          attachedDatabase.typeMapping.read(
            i0.DriftSqlType.string,
            data['${effectivePrefix}name'],
          )!,
      version:
          attachedDatabase.typeMapping.read(
            i0.DriftSqlType.int,
            data['${effectivePrefix}version'],
          )!,
    );
  }

  @override
  $SongFormatsTable createAlias(String alias) {
    return $SongFormatsTable(attachedDatabase, alias);
  }

  @override
  bool get withoutRowId => true;
}

class SongFormatRow extends i0.DataClass
    implements i0.Insertable<i1.SongFormatRow> {
  final String songId;

  /// [SongFormat.formatName].
  final String name;

  /// [SongFormat.version].
  final int version;
  const SongFormatRow({
    required this.songId,
    required this.name,
    required this.version,
  });
  @override
  Map<String, i0.Expression> toColumns(bool nullToAbsent) {
    final map = <String, i0.Expression>{};
    map['song_id'] = i0.Variable<String>(songId);
    map['name'] = i0.Variable<String>(name);
    map['version'] = i0.Variable<int>(version);
    return map;
  }

  i1.SongFormatsCompanion toCompanion(bool nullToAbsent) {
    return i1.SongFormatsCompanion(
      songId: i0.Value(songId),
      name: i0.Value(name),
      version: i0.Value(version),
    );
  }

  factory SongFormatRow.fromJson(
    Map<String, dynamic> json, {
    i0.ValueSerializer? serializer,
  }) {
    serializer ??= i0.driftRuntimeOptions.defaultSerializer;
    return SongFormatRow(
      songId: serializer.fromJson<String>(json['songId']),
      name: serializer.fromJson<String>(json['name']),
      version: serializer.fromJson<int>(json['version']),
    );
  }
  @override
  Map<String, dynamic> toJson({i0.ValueSerializer? serializer}) {
    serializer ??= i0.driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'songId': serializer.toJson<String>(songId),
      'name': serializer.toJson<String>(name),
      'version': serializer.toJson<int>(version),
    };
  }

  i1.SongFormatRow copyWith({String? songId, String? name, int? version}) =>
      i1.SongFormatRow(
        songId: songId ?? this.songId,
        name: name ?? this.name,
        version: version ?? this.version,
      );
  SongFormatRow copyWithCompanion(i1.SongFormatsCompanion data) {
    return SongFormatRow(
      songId: data.songId.present ? data.songId.value : this.songId,
      name: data.name.present ? data.name.value : this.name,
      version: data.version.present ? data.version.value : this.version,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SongFormatRow(')
          ..write('songId: $songId, ')
          ..write('name: $name, ')
          ..write('version: $version')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(songId, name, version);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is i1.SongFormatRow &&
          other.songId == this.songId &&
          other.name == this.name &&
          other.version == this.version);
}

class SongFormatsCompanion extends i0.UpdateCompanion<i1.SongFormatRow> {
  final i0.Value<String> songId;
  final i0.Value<String> name;
  final i0.Value<int> version;
  const SongFormatsCompanion({
    this.songId = const i0.Value.absent(),
    this.name = const i0.Value.absent(),
    this.version = const i0.Value.absent(),
  });
  SongFormatsCompanion.insert({
    required String songId,
    required String name,
    required int version,
  }) : songId = i0.Value(songId),
       name = i0.Value(name),
       version = i0.Value(version);
  static i0.Insertable<i1.SongFormatRow> custom({
    i0.Expression<String>? songId,
    i0.Expression<String>? name,
    i0.Expression<int>? version,
  }) {
    return i0.RawValuesInsertable({
      if (songId != null) 'song_id': songId,
      if (name != null) 'name': name,
      if (version != null) 'version': version,
    });
  }

  i1.SongFormatsCompanion copyWith({
    i0.Value<String>? songId,
    i0.Value<String>? name,
    i0.Value<int>? version,
  }) {
    return i1.SongFormatsCompanion(
      songId: songId ?? this.songId,
      name: name ?? this.name,
      version: version ?? this.version,
    );
  }

  @override
  Map<String, i0.Expression> toColumns(bool nullToAbsent) {
    final map = <String, i0.Expression>{};
    if (songId.present) {
      map['song_id'] = i0.Variable<String>(songId.value);
    }
    if (name.present) {
      map['name'] = i0.Variable<String>(name.value);
    }
    if (version.present) {
      map['version'] = i0.Variable<int>(version.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SongFormatsCompanion(')
          ..write('songId: $songId, ')
          ..write('name: $name, ')
          ..write('version: $version')
          ..write(')'))
        .toString();
  }
}
