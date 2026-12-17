// dart format width=80
// ignore_for_file: type=lint
import 'package:drift/drift.dart' as i0;
import 'package:harcapp_core/song_book/songs_db/songs_schema.drift.dart' as i1;
import 'package:drift/internal/modular.dart' as i2;
import 'package:drift/src/runtime/query_builder/query_builder.dart' as i3;
import 'package:harcapp_core/song_book/songs_db/songs_schema.dart' as i4;
import 'package:drift/src/runtime/api/runtime_api.dart' as i5;

typedef $$SongsTableCreateCompanionBuilder =
    i1.SongsCompanion Function({
      required String id,
      required String title,
      required String hidTitles,
      required String authors,
      required String composers,
      required String performers,
      required String tags,
      required String origins,
      i0.Value<String?> releaseDate,
      required bool showRelDateMonth,
      required bool showRelDateDay,
      i0.Value<String?> ytVideoId,
      i0.Value<String?> contributorEmail,
      i0.Value<String?> contributionDate,
      i0.Value<String?> contributionRulesVersion,
      i0.Value<int> rowid,
    });
typedef $$SongsTableUpdateCompanionBuilder =
    i1.SongsCompanion Function({
      i0.Value<String> id,
      i0.Value<String> title,
      i0.Value<String> hidTitles,
      i0.Value<String> authors,
      i0.Value<String> composers,
      i0.Value<String> performers,
      i0.Value<String> tags,
      i0.Value<String> origins,
      i0.Value<String?> releaseDate,
      i0.Value<bool> showRelDateMonth,
      i0.Value<bool> showRelDateDay,
      i0.Value<String?> ytVideoId,
      i0.Value<String?> contributorEmail,
      i0.Value<String?> contributionDate,
      i0.Value<String?> contributionRulesVersion,
      i0.Value<int> rowid,
    });

final class $$SongsTableReferences
    extends
        i0.BaseReferences<i0.GeneratedDatabase, i1.$SongsTable, i1.SongRow> {
  $$SongsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static i0.MultiTypedResultKey<i1.$SongIndexTable, List<i1.SongIndexRow>>
  _songIndexRefsTable(i0.GeneratedDatabase db) => i0
      .MultiTypedResultKey.fromTable(
    i2.ReadDatabaseContainer(db).resultSet<i1.$SongIndexTable>('song_index'),
    aliasName: 'songs__id__song_index__song_id',
  );

  i1.$$SongIndexTableProcessedTableManager get songIndexRefs {
    final manager = i1
        .$$SongIndexTableTableManager(
          $_db,
          i2.ReadDatabaseContainer(
            $_db,
          ).resultSet<i1.$SongIndexTable>('song_index'),
        )
        .filter((f) => f.songId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_songIndexRefsTable($_db));
    return i0.ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static i0.MultiTypedResultKey<i1.$SongPartsTable, List<i1.SongPartRow>>
  _songPartsRefsTable(i0.GeneratedDatabase db) => i0
      .MultiTypedResultKey.fromTable(
    i2.ReadDatabaseContainer(db).resultSet<i1.$SongPartsTable>('song_parts'),
    aliasName: 'songs__id__song_parts__song_id',
  );

  i1.$$SongPartsTableProcessedTableManager get songPartsRefs {
    final manager = i1
        .$$SongPartsTableTableManager(
          $_db,
          i2.ReadDatabaseContainer(
            $_db,
          ).resultSet<i1.$SongPartsTable>('song_parts'),
        )
        .filter((f) => f.songId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_songPartsRefsTable($_db));
    return i0.ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static i0.MultiTypedResultKey<
    i1.$SongContributorsTable,
    List<i1.SongContributorRow>
  >
  _songContributorsRefsTable(i0.GeneratedDatabase db) =>
      i0.MultiTypedResultKey.fromTable(
        i2.ReadDatabaseContainer(
          db,
        ).resultSet<i1.$SongContributorsTable>('song_contributors'),
        aliasName: 'songs__id__song_contributors__song_id',
      );

  i1.$$SongContributorsTableProcessedTableManager get songContributorsRefs {
    final manager = i1
        .$$SongContributorsTableTableManager(
          $_db,
          i2.ReadDatabaseContainer(
            $_db,
          ).resultSet<i1.$SongContributorsTable>('song_contributors'),
        )
        .filter((f) => f.songId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _songContributorsRefsTable($_db),
    );
    return i0.ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$SongsTableFilterComposer
    extends i0.Composer<i0.GeneratedDatabase, i1.$SongsTable> {
  $$SongsTableFilterComposer({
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

  i0.ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => i0.ColumnFilters(column),
  );

  i0.ColumnFilters<String> get hidTitles => $composableBuilder(
    column: $table.hidTitles,
    builder: (column) => i0.ColumnFilters(column),
  );

  i0.ColumnFilters<String> get authors => $composableBuilder(
    column: $table.authors,
    builder: (column) => i0.ColumnFilters(column),
  );

  i0.ColumnFilters<String> get composers => $composableBuilder(
    column: $table.composers,
    builder: (column) => i0.ColumnFilters(column),
  );

  i0.ColumnFilters<String> get performers => $composableBuilder(
    column: $table.performers,
    builder: (column) => i0.ColumnFilters(column),
  );

  i0.ColumnFilters<String> get tags => $composableBuilder(
    column: $table.tags,
    builder: (column) => i0.ColumnFilters(column),
  );

  i0.ColumnFilters<String> get origins => $composableBuilder(
    column: $table.origins,
    builder: (column) => i0.ColumnFilters(column),
  );

  i0.ColumnFilters<String> get releaseDate => $composableBuilder(
    column: $table.releaseDate,
    builder: (column) => i0.ColumnFilters(column),
  );

  i0.ColumnFilters<bool> get showRelDateMonth => $composableBuilder(
    column: $table.showRelDateMonth,
    builder: (column) => i0.ColumnFilters(column),
  );

  i0.ColumnFilters<bool> get showRelDateDay => $composableBuilder(
    column: $table.showRelDateDay,
    builder: (column) => i0.ColumnFilters(column),
  );

  i0.ColumnFilters<String> get ytVideoId => $composableBuilder(
    column: $table.ytVideoId,
    builder: (column) => i0.ColumnFilters(column),
  );

  i0.ColumnFilters<String> get contributorEmail => $composableBuilder(
    column: $table.contributorEmail,
    builder: (column) => i0.ColumnFilters(column),
  );

  i0.ColumnFilters<String> get contributionDate => $composableBuilder(
    column: $table.contributionDate,
    builder: (column) => i0.ColumnFilters(column),
  );

  i0.ColumnFilters<String> get contributionRulesVersion => $composableBuilder(
    column: $table.contributionRulesVersion,
    builder: (column) => i0.ColumnFilters(column),
  );

  i0.Expression<bool> songIndexRefs(
    i0.Expression<bool> Function(i1.$$SongIndexTableFilterComposer f) f,
  ) {
    final i1.$$SongIndexTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: i2.ReadDatabaseContainer(
        $db,
      ).resultSet<i1.$SongIndexTable>('song_index'),
      getReferencedColumn: (t) => t.songId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => i1.$$SongIndexTableFilterComposer(
            $db: $db,
            $table: i2.ReadDatabaseContainer(
              $db,
            ).resultSet<i1.$SongIndexTable>('song_index'),
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  i0.Expression<bool> songPartsRefs(
    i0.Expression<bool> Function(i1.$$SongPartsTableFilterComposer f) f,
  ) {
    final i1.$$SongPartsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: i2.ReadDatabaseContainer(
        $db,
      ).resultSet<i1.$SongPartsTable>('song_parts'),
      getReferencedColumn: (t) => t.songId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => i1.$$SongPartsTableFilterComposer(
            $db: $db,
            $table: i2.ReadDatabaseContainer(
              $db,
            ).resultSet<i1.$SongPartsTable>('song_parts'),
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  i0.Expression<bool> songContributorsRefs(
    i0.Expression<bool> Function(i1.$$SongContributorsTableFilterComposer f) f,
  ) {
    final i1.$$SongContributorsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: i2.ReadDatabaseContainer(
        $db,
      ).resultSet<i1.$SongContributorsTable>('song_contributors'),
      getReferencedColumn: (t) => t.songId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => i1.$$SongContributorsTableFilterComposer(
            $db: $db,
            $table: i2.ReadDatabaseContainer(
              $db,
            ).resultSet<i1.$SongContributorsTable>('song_contributors'),
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$SongsTableOrderingComposer
    extends i0.Composer<i0.GeneratedDatabase, i1.$SongsTable> {
  $$SongsTableOrderingComposer({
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

  i0.ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => i0.ColumnOrderings(column),
  );

  i0.ColumnOrderings<String> get hidTitles => $composableBuilder(
    column: $table.hidTitles,
    builder: (column) => i0.ColumnOrderings(column),
  );

  i0.ColumnOrderings<String> get authors => $composableBuilder(
    column: $table.authors,
    builder: (column) => i0.ColumnOrderings(column),
  );

  i0.ColumnOrderings<String> get composers => $composableBuilder(
    column: $table.composers,
    builder: (column) => i0.ColumnOrderings(column),
  );

  i0.ColumnOrderings<String> get performers => $composableBuilder(
    column: $table.performers,
    builder: (column) => i0.ColumnOrderings(column),
  );

  i0.ColumnOrderings<String> get tags => $composableBuilder(
    column: $table.tags,
    builder: (column) => i0.ColumnOrderings(column),
  );

  i0.ColumnOrderings<String> get origins => $composableBuilder(
    column: $table.origins,
    builder: (column) => i0.ColumnOrderings(column),
  );

  i0.ColumnOrderings<String> get releaseDate => $composableBuilder(
    column: $table.releaseDate,
    builder: (column) => i0.ColumnOrderings(column),
  );

  i0.ColumnOrderings<bool> get showRelDateMonth => $composableBuilder(
    column: $table.showRelDateMonth,
    builder: (column) => i0.ColumnOrderings(column),
  );

  i0.ColumnOrderings<bool> get showRelDateDay => $composableBuilder(
    column: $table.showRelDateDay,
    builder: (column) => i0.ColumnOrderings(column),
  );

  i0.ColumnOrderings<String> get ytVideoId => $composableBuilder(
    column: $table.ytVideoId,
    builder: (column) => i0.ColumnOrderings(column),
  );

  i0.ColumnOrderings<String> get contributorEmail => $composableBuilder(
    column: $table.contributorEmail,
    builder: (column) => i0.ColumnOrderings(column),
  );

  i0.ColumnOrderings<String> get contributionDate => $composableBuilder(
    column: $table.contributionDate,
    builder: (column) => i0.ColumnOrderings(column),
  );

  i0.ColumnOrderings<String> get contributionRulesVersion => $composableBuilder(
    column: $table.contributionRulesVersion,
    builder: (column) => i0.ColumnOrderings(column),
  );
}

class $$SongsTableAnnotationComposer
    extends i0.Composer<i0.GeneratedDatabase, i1.$SongsTable> {
  $$SongsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  i0.GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  i0.GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  i0.GeneratedColumn<String> get hidTitles =>
      $composableBuilder(column: $table.hidTitles, builder: (column) => column);

  i0.GeneratedColumn<String> get authors =>
      $composableBuilder(column: $table.authors, builder: (column) => column);

  i0.GeneratedColumn<String> get composers =>
      $composableBuilder(column: $table.composers, builder: (column) => column);

  i0.GeneratedColumn<String> get performers => $composableBuilder(
    column: $table.performers,
    builder: (column) => column,
  );

  i0.GeneratedColumn<String> get tags =>
      $composableBuilder(column: $table.tags, builder: (column) => column);

  i0.GeneratedColumn<String> get origins =>
      $composableBuilder(column: $table.origins, builder: (column) => column);

  i0.GeneratedColumn<String> get releaseDate => $composableBuilder(
    column: $table.releaseDate,
    builder: (column) => column,
  );

  i0.GeneratedColumn<bool> get showRelDateMonth => $composableBuilder(
    column: $table.showRelDateMonth,
    builder: (column) => column,
  );

  i0.GeneratedColumn<bool> get showRelDateDay => $composableBuilder(
    column: $table.showRelDateDay,
    builder: (column) => column,
  );

  i0.GeneratedColumn<String> get ytVideoId =>
      $composableBuilder(column: $table.ytVideoId, builder: (column) => column);

  i0.GeneratedColumn<String> get contributorEmail => $composableBuilder(
    column: $table.contributorEmail,
    builder: (column) => column,
  );

  i0.GeneratedColumn<String> get contributionDate => $composableBuilder(
    column: $table.contributionDate,
    builder: (column) => column,
  );

  i0.GeneratedColumn<String> get contributionRulesVersion => $composableBuilder(
    column: $table.contributionRulesVersion,
    builder: (column) => column,
  );

  i0.Expression<T> songIndexRefs<T extends Object>(
    i0.Expression<T> Function(i1.$$SongIndexTableAnnotationComposer a) f,
  ) {
    final i1.$$SongIndexTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: i2.ReadDatabaseContainer(
        $db,
      ).resultSet<i1.$SongIndexTable>('song_index'),
      getReferencedColumn: (t) => t.songId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => i1.$$SongIndexTableAnnotationComposer(
            $db: $db,
            $table: i2.ReadDatabaseContainer(
              $db,
            ).resultSet<i1.$SongIndexTable>('song_index'),
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  i0.Expression<T> songPartsRefs<T extends Object>(
    i0.Expression<T> Function(i1.$$SongPartsTableAnnotationComposer a) f,
  ) {
    final i1.$$SongPartsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: i2.ReadDatabaseContainer(
        $db,
      ).resultSet<i1.$SongPartsTable>('song_parts'),
      getReferencedColumn: (t) => t.songId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => i1.$$SongPartsTableAnnotationComposer(
            $db: $db,
            $table: i2.ReadDatabaseContainer(
              $db,
            ).resultSet<i1.$SongPartsTable>('song_parts'),
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  i0.Expression<T> songContributorsRefs<T extends Object>(
    i0.Expression<T> Function(i1.$$SongContributorsTableAnnotationComposer a) f,
  ) {
    final i1.$$SongContributorsTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: i2.ReadDatabaseContainer(
            $db,
          ).resultSet<i1.$SongContributorsTable>('song_contributors'),
          getReferencedColumn: (t) => t.songId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => i1.$$SongContributorsTableAnnotationComposer(
                $db: $db,
                $table: i2.ReadDatabaseContainer(
                  $db,
                ).resultSet<i1.$SongContributorsTable>('song_contributors'),
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }
}

class $$SongsTableTableManager
    extends
        i0.RootTableManager<
          i0.GeneratedDatabase,
          i1.$SongsTable,
          i1.SongRow,
          i1.$$SongsTableFilterComposer,
          i1.$$SongsTableOrderingComposer,
          i1.$$SongsTableAnnotationComposer,
          $$SongsTableCreateCompanionBuilder,
          $$SongsTableUpdateCompanionBuilder,
          (i1.SongRow, i1.$$SongsTableReferences),
          i1.SongRow,
          i0.PrefetchHooks Function({
            bool songIndexRefs,
            bool songPartsRefs,
            bool songContributorsRefs,
          })
        > {
  $$SongsTableTableManager(i0.GeneratedDatabase db, i1.$SongsTable table)
    : super(
        i0.TableManagerState(
          db: db,
          table: table,
          createFilteringComposer:
              () => i1.$$SongsTableFilterComposer($db: db, $table: table),
          createOrderingComposer:
              () => i1.$$SongsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer:
              () => i1.$$SongsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                i0.Value<String> id = const i0.Value.absent(),
                i0.Value<String> title = const i0.Value.absent(),
                i0.Value<String> hidTitles = const i0.Value.absent(),
                i0.Value<String> authors = const i0.Value.absent(),
                i0.Value<String> composers = const i0.Value.absent(),
                i0.Value<String> performers = const i0.Value.absent(),
                i0.Value<String> tags = const i0.Value.absent(),
                i0.Value<String> origins = const i0.Value.absent(),
                i0.Value<String?> releaseDate = const i0.Value.absent(),
                i0.Value<bool> showRelDateMonth = const i0.Value.absent(),
                i0.Value<bool> showRelDateDay = const i0.Value.absent(),
                i0.Value<String?> ytVideoId = const i0.Value.absent(),
                i0.Value<String?> contributorEmail = const i0.Value.absent(),
                i0.Value<String?> contributionDate = const i0.Value.absent(),
                i0.Value<String?> contributionRulesVersion =
                    const i0.Value.absent(),
                i0.Value<int> rowid = const i0.Value.absent(),
              }) => i1.SongsCompanion(
                id: id,
                title: title,
                hidTitles: hidTitles,
                authors: authors,
                composers: composers,
                performers: performers,
                tags: tags,
                origins: origins,
                releaseDate: releaseDate,
                showRelDateMonth: showRelDateMonth,
                showRelDateDay: showRelDateDay,
                ytVideoId: ytVideoId,
                contributorEmail: contributorEmail,
                contributionDate: contributionDate,
                contributionRulesVersion: contributionRulesVersion,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String title,
                required String hidTitles,
                required String authors,
                required String composers,
                required String performers,
                required String tags,
                required String origins,
                i0.Value<String?> releaseDate = const i0.Value.absent(),
                required bool showRelDateMonth,
                required bool showRelDateDay,
                i0.Value<String?> ytVideoId = const i0.Value.absent(),
                i0.Value<String?> contributorEmail = const i0.Value.absent(),
                i0.Value<String?> contributionDate = const i0.Value.absent(),
                i0.Value<String?> contributionRulesVersion =
                    const i0.Value.absent(),
                i0.Value<int> rowid = const i0.Value.absent(),
              }) => i1.SongsCompanion.insert(
                id: id,
                title: title,
                hidTitles: hidTitles,
                authors: authors,
                composers: composers,
                performers: performers,
                tags: tags,
                origins: origins,
                releaseDate: releaseDate,
                showRelDateMonth: showRelDateMonth,
                showRelDateDay: showRelDateDay,
                ytVideoId: ytVideoId,
                contributorEmail: contributorEmail,
                contributionDate: contributionDate,
                contributionRulesVersion: contributionRulesVersion,
                rowid: rowid,
              ),
          withReferenceMapper:
              (p0) =>
                  p0
                      .map(
                        (e) => (
                          e.readTable<i1.$SongsTable, i1.SongRow>(table),
                          i1.$$SongsTableReferences(db, table, e),
                        ),
                      )
                      .toList(),
          prefetchHooksCallback: ({
            songIndexRefs = false,
            songPartsRefs = false,
            songContributorsRefs = false,
          }) {
            return i0.PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [
                if (songIndexRefs)
                  i2.ReadDatabaseContainer(
                    db,
                  ).resultSet<i1.$SongIndexTable>('song_index'),
                if (songPartsRefs)
                  i2.ReadDatabaseContainer(
                    db,
                  ).resultSet<i1.$SongPartsTable>('song_parts'),
                if (songContributorsRefs)
                  i2.ReadDatabaseContainer(
                    db,
                  ).resultSet<i1.$SongContributorsTable>('song_contributors'),
              ],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (songIndexRefs)
                    await i0.$_getPrefetchedDataByColumns<
                      i1.SongRow,
                      i1.$SongsTable,
                      i1.SongIndexRow,
                      i1.$SongIndexTable
                    >(
                      currentTable: table,
                      referencedTable: i1.$$SongsTableReferences
                          ._songIndexRefsTable(db),
                      managerFromTypedResult:
                          (p0) =>
                              i1
                                  .$$SongsTableReferences(db, table, p0)
                                  .songIndexRefs,
                      currentColumn: 'id',
                      referencedColumn: 'song_id',
                      typedResults: items,
                    ),
                  if (songPartsRefs)
                    await i0.$_getPrefetchedDataByColumns<
                      i1.SongRow,
                      i1.$SongsTable,
                      i1.SongPartRow,
                      i1.$SongPartsTable
                    >(
                      currentTable: table,
                      referencedTable: i1.$$SongsTableReferences
                          ._songPartsRefsTable(db),
                      managerFromTypedResult:
                          (p0) =>
                              i1
                                  .$$SongsTableReferences(db, table, p0)
                                  .songPartsRefs,
                      currentColumn: 'id',
                      referencedColumn: 'song_id',
                      typedResults: items,
                    ),
                  if (songContributorsRefs)
                    await i0.$_getPrefetchedDataByColumns<
                      i1.SongRow,
                      i1.$SongsTable,
                      i1.SongContributorRow,
                      i1.$SongContributorsTable
                    >(
                      currentTable: table,
                      referencedTable: i1.$$SongsTableReferences
                          ._songContributorsRefsTable(db),
                      managerFromTypedResult:
                          (p0) =>
                              i1
                                  .$$SongsTableReferences(db, table, p0)
                                  .songContributorsRefs,
                      currentColumn: 'id',
                      referencedColumn: 'song_id',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$SongsTableProcessedTableManager =
    i0.ProcessedTableManager<
      i0.GeneratedDatabase,
      i1.$SongsTable,
      i1.SongRow,
      i1.$$SongsTableFilterComposer,
      i1.$$SongsTableOrderingComposer,
      i1.$$SongsTableAnnotationComposer,
      $$SongsTableCreateCompanionBuilder,
      $$SongsTableUpdateCompanionBuilder,
      (i1.SongRow, i1.$$SongsTableReferences),
      i1.SongRow,
      i0.PrefetchHooks Function({
        bool songIndexRefs,
        bool songPartsRefs,
        bool songContributorsRefs,
      })
    >;
typedef $$SongIndexTableCreateCompanionBuilder =
    i1.SongIndexCompanion Function({
      required String songId,
      required int position,
      required bool hasChords,
    });
typedef $$SongIndexTableUpdateCompanionBuilder =
    i1.SongIndexCompanion Function({
      i0.Value<String> songId,
      i0.Value<int> position,
      i0.Value<bool> hasChords,
    });

final class $$SongIndexTableReferences
    extends
        i0.BaseReferences<
          i0.GeneratedDatabase,
          i1.$SongIndexTable,
          i1.SongIndexRow
        > {
  $$SongIndexTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static i1.$SongsTable _songIdTable(i0.GeneratedDatabase db) =>
      i2.ReadDatabaseContainer(db)
          .resultSet<i1.$SongsTable>('songs')
          .createAlias('song_index__song_id__songs__id');

  i1.$$SongsTableProcessedTableManager get songId {
    final $_column = $_itemColumn<String>('song_id')!;

    final manager = i1
        .$$SongsTableTableManager(
          $_db,
          i2.ReadDatabaseContainer($_db).resultSet<i1.$SongsTable>('songs'),
        )
        .filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_songIdTable($_db));
    if (item == null) return manager;
    return i0.ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$SongIndexTableFilterComposer
    extends i0.Composer<i0.GeneratedDatabase, i1.$SongIndexTable> {
  $$SongIndexTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  i0.ColumnFilters<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => i0.ColumnFilters(column),
  );

  i0.ColumnFilters<bool> get hasChords => $composableBuilder(
    column: $table.hasChords,
    builder: (column) => i0.ColumnFilters(column),
  );

  i1.$$SongsTableFilterComposer get songId {
    final i1.$$SongsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.songId,
      referencedTable: i2.ReadDatabaseContainer(
        $db,
      ).resultSet<i1.$SongsTable>('songs'),
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => i1.$$SongsTableFilterComposer(
            $db: $db,
            $table: i2.ReadDatabaseContainer(
              $db,
            ).resultSet<i1.$SongsTable>('songs'),
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SongIndexTableOrderingComposer
    extends i0.Composer<i0.GeneratedDatabase, i1.$SongIndexTable> {
  $$SongIndexTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  i0.ColumnOrderings<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => i0.ColumnOrderings(column),
  );

  i0.ColumnOrderings<bool> get hasChords => $composableBuilder(
    column: $table.hasChords,
    builder: (column) => i0.ColumnOrderings(column),
  );

  i1.$$SongsTableOrderingComposer get songId {
    final i1.$$SongsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.songId,
      referencedTable: i2.ReadDatabaseContainer(
        $db,
      ).resultSet<i1.$SongsTable>('songs'),
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => i1.$$SongsTableOrderingComposer(
            $db: $db,
            $table: i2.ReadDatabaseContainer(
              $db,
            ).resultSet<i1.$SongsTable>('songs'),
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SongIndexTableAnnotationComposer
    extends i0.Composer<i0.GeneratedDatabase, i1.$SongIndexTable> {
  $$SongIndexTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  i0.GeneratedColumn<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => column);

  i0.GeneratedColumn<bool> get hasChords =>
      $composableBuilder(column: $table.hasChords, builder: (column) => column);

  i1.$$SongsTableAnnotationComposer get songId {
    final i1.$$SongsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.songId,
      referencedTable: i2.ReadDatabaseContainer(
        $db,
      ).resultSet<i1.$SongsTable>('songs'),
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => i1.$$SongsTableAnnotationComposer(
            $db: $db,
            $table: i2.ReadDatabaseContainer(
              $db,
            ).resultSet<i1.$SongsTable>('songs'),
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SongIndexTableTableManager
    extends
        i0.RootTableManager<
          i0.GeneratedDatabase,
          i1.$SongIndexTable,
          i1.SongIndexRow,
          i1.$$SongIndexTableFilterComposer,
          i1.$$SongIndexTableOrderingComposer,
          i1.$$SongIndexTableAnnotationComposer,
          $$SongIndexTableCreateCompanionBuilder,
          $$SongIndexTableUpdateCompanionBuilder,
          (i1.SongIndexRow, i1.$$SongIndexTableReferences),
          i1.SongIndexRow,
          i0.PrefetchHooks Function({bool songId})
        > {
  $$SongIndexTableTableManager(
    i0.GeneratedDatabase db,
    i1.$SongIndexTable table,
  ) : super(
        i0.TableManagerState(
          db: db,
          table: table,
          createFilteringComposer:
              () => i1.$$SongIndexTableFilterComposer($db: db, $table: table),
          createOrderingComposer:
              () => i1.$$SongIndexTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer:
              () =>
                  i1.$$SongIndexTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                i0.Value<String> songId = const i0.Value.absent(),
                i0.Value<int> position = const i0.Value.absent(),
                i0.Value<bool> hasChords = const i0.Value.absent(),
              }) => i1.SongIndexCompanion(
                songId: songId,
                position: position,
                hasChords: hasChords,
              ),
          createCompanionCallback:
              ({
                required String songId,
                required int position,
                required bool hasChords,
              }) => i1.SongIndexCompanion.insert(
                songId: songId,
                position: position,
                hasChords: hasChords,
              ),
          withReferenceMapper:
              (p0) =>
                  p0
                      .map(
                        (e) => (
                          e.readTable<i1.$SongIndexTable, i1.SongIndexRow>(
                            table,
                          ),
                          i1.$$SongIndexTableReferences(db, table, e),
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
                            referencedTable: i1.$$SongIndexTableReferences
                                ._songIdTable(db),
                            referencedColumn:
                                i1.$$SongIndexTableReferences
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

typedef $$SongIndexTableProcessedTableManager =
    i0.ProcessedTableManager<
      i0.GeneratedDatabase,
      i1.$SongIndexTable,
      i1.SongIndexRow,
      i1.$$SongIndexTableFilterComposer,
      i1.$$SongIndexTableOrderingComposer,
      i1.$$SongIndexTableAnnotationComposer,
      $$SongIndexTableCreateCompanionBuilder,
      $$SongIndexTableUpdateCompanionBuilder,
      (i1.SongIndexRow, i1.$$SongIndexTableReferences),
      i1.SongIndexRow,
      i0.PrefetchHooks Function({bool songId})
    >;
typedef $$SongPartsTableCreateCompanionBuilder =
    i1.SongPartsCompanion Function({
      required String songId,
      required int position,
      required i4.SongPartKind kind,
      i0.Value<String?> partText,
      i0.Value<String?> chords,
      i0.Value<bool?> shift,
      i0.Value<int?> times,
    });
typedef $$SongPartsTableUpdateCompanionBuilder =
    i1.SongPartsCompanion Function({
      i0.Value<String> songId,
      i0.Value<int> position,
      i0.Value<i4.SongPartKind> kind,
      i0.Value<String?> partText,
      i0.Value<String?> chords,
      i0.Value<bool?> shift,
      i0.Value<int?> times,
    });

final class $$SongPartsTableReferences
    extends
        i0.BaseReferences<
          i0.GeneratedDatabase,
          i1.$SongPartsTable,
          i1.SongPartRow
        > {
  $$SongPartsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static i1.$SongsTable _songIdTable(i0.GeneratedDatabase db) =>
      i2.ReadDatabaseContainer(db)
          .resultSet<i1.$SongsTable>('songs')
          .createAlias('song_parts__song_id__songs__id');

  i1.$$SongsTableProcessedTableManager get songId {
    final $_column = $_itemColumn<String>('song_id')!;

    final manager = i1
        .$$SongsTableTableManager(
          $_db,
          i2.ReadDatabaseContainer($_db).resultSet<i1.$SongsTable>('songs'),
        )
        .filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_songIdTable($_db));
    if (item == null) return manager;
    return i0.ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$SongPartsTableFilterComposer
    extends i0.Composer<i0.GeneratedDatabase, i1.$SongPartsTable> {
  $$SongPartsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  i0.ColumnFilters<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => i0.ColumnFilters(column),
  );

  i0.ColumnWithTypeConverterFilters<i4.SongPartKind, i4.SongPartKind, String>
  get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => i0.ColumnWithTypeConverterFilters(column),
  );

  i0.ColumnFilters<String> get partText => $composableBuilder(
    column: $table.partText,
    builder: (column) => i0.ColumnFilters(column),
  );

  i0.ColumnFilters<String> get chords => $composableBuilder(
    column: $table.chords,
    builder: (column) => i0.ColumnFilters(column),
  );

  i0.ColumnFilters<bool> get shift => $composableBuilder(
    column: $table.shift,
    builder: (column) => i0.ColumnFilters(column),
  );

  i0.ColumnFilters<int> get times => $composableBuilder(
    column: $table.times,
    builder: (column) => i0.ColumnFilters(column),
  );

  i1.$$SongsTableFilterComposer get songId {
    final i1.$$SongsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.songId,
      referencedTable: i2.ReadDatabaseContainer(
        $db,
      ).resultSet<i1.$SongsTable>('songs'),
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => i1.$$SongsTableFilterComposer(
            $db: $db,
            $table: i2.ReadDatabaseContainer(
              $db,
            ).resultSet<i1.$SongsTable>('songs'),
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SongPartsTableOrderingComposer
    extends i0.Composer<i0.GeneratedDatabase, i1.$SongPartsTable> {
  $$SongPartsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  i0.ColumnOrderings<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => i0.ColumnOrderings(column),
  );

  i0.ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => i0.ColumnOrderings(column),
  );

  i0.ColumnOrderings<String> get partText => $composableBuilder(
    column: $table.partText,
    builder: (column) => i0.ColumnOrderings(column),
  );

  i0.ColumnOrderings<String> get chords => $composableBuilder(
    column: $table.chords,
    builder: (column) => i0.ColumnOrderings(column),
  );

  i0.ColumnOrderings<bool> get shift => $composableBuilder(
    column: $table.shift,
    builder: (column) => i0.ColumnOrderings(column),
  );

  i0.ColumnOrderings<int> get times => $composableBuilder(
    column: $table.times,
    builder: (column) => i0.ColumnOrderings(column),
  );

  i1.$$SongsTableOrderingComposer get songId {
    final i1.$$SongsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.songId,
      referencedTable: i2.ReadDatabaseContainer(
        $db,
      ).resultSet<i1.$SongsTable>('songs'),
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => i1.$$SongsTableOrderingComposer(
            $db: $db,
            $table: i2.ReadDatabaseContainer(
              $db,
            ).resultSet<i1.$SongsTable>('songs'),
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SongPartsTableAnnotationComposer
    extends i0.Composer<i0.GeneratedDatabase, i1.$SongPartsTable> {
  $$SongPartsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  i0.GeneratedColumn<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => column);

  i0.GeneratedColumnWithTypeConverter<i4.SongPartKind, String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  i0.GeneratedColumn<String> get partText =>
      $composableBuilder(column: $table.partText, builder: (column) => column);

  i0.GeneratedColumn<String> get chords =>
      $composableBuilder(column: $table.chords, builder: (column) => column);

  i0.GeneratedColumn<bool> get shift =>
      $composableBuilder(column: $table.shift, builder: (column) => column);

  i0.GeneratedColumn<int> get times =>
      $composableBuilder(column: $table.times, builder: (column) => column);

  i1.$$SongsTableAnnotationComposer get songId {
    final i1.$$SongsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.songId,
      referencedTable: i2.ReadDatabaseContainer(
        $db,
      ).resultSet<i1.$SongsTable>('songs'),
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => i1.$$SongsTableAnnotationComposer(
            $db: $db,
            $table: i2.ReadDatabaseContainer(
              $db,
            ).resultSet<i1.$SongsTable>('songs'),
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SongPartsTableTableManager
    extends
        i0.RootTableManager<
          i0.GeneratedDatabase,
          i1.$SongPartsTable,
          i1.SongPartRow,
          i1.$$SongPartsTableFilterComposer,
          i1.$$SongPartsTableOrderingComposer,
          i1.$$SongPartsTableAnnotationComposer,
          $$SongPartsTableCreateCompanionBuilder,
          $$SongPartsTableUpdateCompanionBuilder,
          (i1.SongPartRow, i1.$$SongPartsTableReferences),
          i1.SongPartRow,
          i0.PrefetchHooks Function({bool songId})
        > {
  $$SongPartsTableTableManager(
    i0.GeneratedDatabase db,
    i1.$SongPartsTable table,
  ) : super(
        i0.TableManagerState(
          db: db,
          table: table,
          createFilteringComposer:
              () => i1.$$SongPartsTableFilterComposer($db: db, $table: table),
          createOrderingComposer:
              () => i1.$$SongPartsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer:
              () =>
                  i1.$$SongPartsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                i0.Value<String> songId = const i0.Value.absent(),
                i0.Value<int> position = const i0.Value.absent(),
                i0.Value<i4.SongPartKind> kind = const i0.Value.absent(),
                i0.Value<String?> partText = const i0.Value.absent(),
                i0.Value<String?> chords = const i0.Value.absent(),
                i0.Value<bool?> shift = const i0.Value.absent(),
                i0.Value<int?> times = const i0.Value.absent(),
              }) => i1.SongPartsCompanion(
                songId: songId,
                position: position,
                kind: kind,
                partText: partText,
                chords: chords,
                shift: shift,
                times: times,
              ),
          createCompanionCallback:
              ({
                required String songId,
                required int position,
                required i4.SongPartKind kind,
                i0.Value<String?> partText = const i0.Value.absent(),
                i0.Value<String?> chords = const i0.Value.absent(),
                i0.Value<bool?> shift = const i0.Value.absent(),
                i0.Value<int?> times = const i0.Value.absent(),
              }) => i1.SongPartsCompanion.insert(
                songId: songId,
                position: position,
                kind: kind,
                partText: partText,
                chords: chords,
                shift: shift,
                times: times,
              ),
          withReferenceMapper:
              (p0) =>
                  p0
                      .map(
                        (e) => (
                          e.readTable<i1.$SongPartsTable, i1.SongPartRow>(
                            table,
                          ),
                          i1.$$SongPartsTableReferences(db, table, e),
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
                            referencedTable: i1.$$SongPartsTableReferences
                                ._songIdTable(db),
                            referencedColumn:
                                i1.$$SongPartsTableReferences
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

typedef $$SongPartsTableProcessedTableManager =
    i0.ProcessedTableManager<
      i0.GeneratedDatabase,
      i1.$SongPartsTable,
      i1.SongPartRow,
      i1.$$SongPartsTableFilterComposer,
      i1.$$SongPartsTableOrderingComposer,
      i1.$$SongPartsTableAnnotationComposer,
      $$SongPartsTableCreateCompanionBuilder,
      $$SongPartsTableUpdateCompanionBuilder,
      (i1.SongPartRow, i1.$$SongPartsTableReferences),
      i1.SongPartRow,
      i0.PrefetchHooks Function({bool songId})
    >;
typedef $$SongContributorsTableCreateCompanionBuilder =
    i1.SongContributorsCompanion Function({
      required String songId,
      required int position,
      i0.Value<String?> emailRef,
      i0.Value<String?> userKeyRef,
      i0.Value<String?> person,
    });
typedef $$SongContributorsTableUpdateCompanionBuilder =
    i1.SongContributorsCompanion Function({
      i0.Value<String> songId,
      i0.Value<int> position,
      i0.Value<String?> emailRef,
      i0.Value<String?> userKeyRef,
      i0.Value<String?> person,
    });

final class $$SongContributorsTableReferences
    extends
        i0.BaseReferences<
          i0.GeneratedDatabase,
          i1.$SongContributorsTable,
          i1.SongContributorRow
        > {
  $$SongContributorsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static i1.$SongsTable _songIdTable(i0.GeneratedDatabase db) =>
      i2.ReadDatabaseContainer(db)
          .resultSet<i1.$SongsTable>('songs')
          .createAlias('song_contributors__song_id__songs__id');

  i1.$$SongsTableProcessedTableManager get songId {
    final $_column = $_itemColumn<String>('song_id')!;

    final manager = i1
        .$$SongsTableTableManager(
          $_db,
          i2.ReadDatabaseContainer($_db).resultSet<i1.$SongsTable>('songs'),
        )
        .filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_songIdTable($_db));
    if (item == null) return manager;
    return i0.ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$SongContributorsTableFilterComposer
    extends i0.Composer<i0.GeneratedDatabase, i1.$SongContributorsTable> {
  $$SongContributorsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  i0.ColumnFilters<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => i0.ColumnFilters(column),
  );

  i0.ColumnFilters<String> get emailRef => $composableBuilder(
    column: $table.emailRef,
    builder: (column) => i0.ColumnFilters(column),
  );

  i0.ColumnFilters<String> get userKeyRef => $composableBuilder(
    column: $table.userKeyRef,
    builder: (column) => i0.ColumnFilters(column),
  );

  i0.ColumnFilters<String> get person => $composableBuilder(
    column: $table.person,
    builder: (column) => i0.ColumnFilters(column),
  );

  i1.$$SongsTableFilterComposer get songId {
    final i1.$$SongsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.songId,
      referencedTable: i2.ReadDatabaseContainer(
        $db,
      ).resultSet<i1.$SongsTable>('songs'),
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => i1.$$SongsTableFilterComposer(
            $db: $db,
            $table: i2.ReadDatabaseContainer(
              $db,
            ).resultSet<i1.$SongsTable>('songs'),
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SongContributorsTableOrderingComposer
    extends i0.Composer<i0.GeneratedDatabase, i1.$SongContributorsTable> {
  $$SongContributorsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  i0.ColumnOrderings<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => i0.ColumnOrderings(column),
  );

  i0.ColumnOrderings<String> get emailRef => $composableBuilder(
    column: $table.emailRef,
    builder: (column) => i0.ColumnOrderings(column),
  );

  i0.ColumnOrderings<String> get userKeyRef => $composableBuilder(
    column: $table.userKeyRef,
    builder: (column) => i0.ColumnOrderings(column),
  );

  i0.ColumnOrderings<String> get person => $composableBuilder(
    column: $table.person,
    builder: (column) => i0.ColumnOrderings(column),
  );

  i1.$$SongsTableOrderingComposer get songId {
    final i1.$$SongsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.songId,
      referencedTable: i2.ReadDatabaseContainer(
        $db,
      ).resultSet<i1.$SongsTable>('songs'),
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => i1.$$SongsTableOrderingComposer(
            $db: $db,
            $table: i2.ReadDatabaseContainer(
              $db,
            ).resultSet<i1.$SongsTable>('songs'),
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SongContributorsTableAnnotationComposer
    extends i0.Composer<i0.GeneratedDatabase, i1.$SongContributorsTable> {
  $$SongContributorsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  i0.GeneratedColumn<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => column);

  i0.GeneratedColumn<String> get emailRef =>
      $composableBuilder(column: $table.emailRef, builder: (column) => column);

  i0.GeneratedColumn<String> get userKeyRef => $composableBuilder(
    column: $table.userKeyRef,
    builder: (column) => column,
  );

  i0.GeneratedColumn<String> get person =>
      $composableBuilder(column: $table.person, builder: (column) => column);

  i1.$$SongsTableAnnotationComposer get songId {
    final i1.$$SongsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.songId,
      referencedTable: i2.ReadDatabaseContainer(
        $db,
      ).resultSet<i1.$SongsTable>('songs'),
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => i1.$$SongsTableAnnotationComposer(
            $db: $db,
            $table: i2.ReadDatabaseContainer(
              $db,
            ).resultSet<i1.$SongsTable>('songs'),
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SongContributorsTableTableManager
    extends
        i0.RootTableManager<
          i0.GeneratedDatabase,
          i1.$SongContributorsTable,
          i1.SongContributorRow,
          i1.$$SongContributorsTableFilterComposer,
          i1.$$SongContributorsTableOrderingComposer,
          i1.$$SongContributorsTableAnnotationComposer,
          $$SongContributorsTableCreateCompanionBuilder,
          $$SongContributorsTableUpdateCompanionBuilder,
          (i1.SongContributorRow, i1.$$SongContributorsTableReferences),
          i1.SongContributorRow,
          i0.PrefetchHooks Function({bool songId})
        > {
  $$SongContributorsTableTableManager(
    i0.GeneratedDatabase db,
    i1.$SongContributorsTable table,
  ) : super(
        i0.TableManagerState(
          db: db,
          table: table,
          createFilteringComposer:
              () => i1.$$SongContributorsTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer:
              () => i1.$$SongContributorsTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer:
              () => i1.$$SongContributorsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                i0.Value<String> songId = const i0.Value.absent(),
                i0.Value<int> position = const i0.Value.absent(),
                i0.Value<String?> emailRef = const i0.Value.absent(),
                i0.Value<String?> userKeyRef = const i0.Value.absent(),
                i0.Value<String?> person = const i0.Value.absent(),
              }) => i1.SongContributorsCompanion(
                songId: songId,
                position: position,
                emailRef: emailRef,
                userKeyRef: userKeyRef,
                person: person,
              ),
          createCompanionCallback:
              ({
                required String songId,
                required int position,
                i0.Value<String?> emailRef = const i0.Value.absent(),
                i0.Value<String?> userKeyRef = const i0.Value.absent(),
                i0.Value<String?> person = const i0.Value.absent(),
              }) => i1.SongContributorsCompanion.insert(
                songId: songId,
                position: position,
                emailRef: emailRef,
                userKeyRef: userKeyRef,
                person: person,
              ),
          withReferenceMapper:
              (p0) =>
                  p0
                      .map(
                        (e) => (
                          e.readTable<
                            i1.$SongContributorsTable,
                            i1.SongContributorRow
                          >(table),
                          i1.$$SongContributorsTableReferences(db, table, e),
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
                            referencedTable: i1
                                .$$SongContributorsTableReferences
                                ._songIdTable(db),
                            referencedColumn:
                                i1.$$SongContributorsTableReferences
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

typedef $$SongContributorsTableProcessedTableManager =
    i0.ProcessedTableManager<
      i0.GeneratedDatabase,
      i1.$SongContributorsTable,
      i1.SongContributorRow,
      i1.$$SongContributorsTableFilterComposer,
      i1.$$SongContributorsTableOrderingComposer,
      i1.$$SongContributorsTableAnnotationComposer,
      $$SongContributorsTableCreateCompanionBuilder,
      $$SongContributorsTableUpdateCompanionBuilder,
      (i1.SongContributorRow, i1.$$SongContributorsTableReferences),
      i1.SongContributorRow,
      i0.PrefetchHooks Function({bool songId})
    >;

class SongHeaderRow extends i0.DataClass {
  final String id;
  final String title;
  final String performers;
  final String tags;
  final String? ytVideoId;
  final bool hasChords;
  final int position;
  const SongHeaderRow({
    required this.id,
    required this.title,
    required this.performers,
    required this.tags,
    this.ytVideoId,
    required this.hasChords,
    required this.position,
  });
  factory SongHeaderRow.fromJson(
    Map<String, dynamic> json, {
    i0.ValueSerializer? serializer,
  }) {
    serializer ??= i0.driftRuntimeOptions.defaultSerializer;
    return SongHeaderRow(
      id: serializer.fromJson<String>(json['id']),
      title: serializer.fromJson<String>(json['title']),
      performers: serializer.fromJson<String>(json['performers']),
      tags: serializer.fromJson<String>(json['tags']),
      ytVideoId: serializer.fromJson<String?>(json['ytVideoId']),
      hasChords: serializer.fromJson<bool>(json['hasChords']),
      position: serializer.fromJson<int>(json['position']),
    );
  }
  @override
  Map<String, dynamic> toJson({i0.ValueSerializer? serializer}) {
    serializer ??= i0.driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'title': serializer.toJson<String>(title),
      'performers': serializer.toJson<String>(performers),
      'tags': serializer.toJson<String>(tags),
      'ytVideoId': serializer.toJson<String?>(ytVideoId),
      'hasChords': serializer.toJson<bool>(hasChords),
      'position': serializer.toJson<int>(position),
    };
  }

  i1.SongHeaderRow copyWith({
    String? id,
    String? title,
    String? performers,
    String? tags,
    i0.Value<String?> ytVideoId = const i0.Value.absent(),
    bool? hasChords,
    int? position,
  }) => i1.SongHeaderRow(
    id: id ?? this.id,
    title: title ?? this.title,
    performers: performers ?? this.performers,
    tags: tags ?? this.tags,
    ytVideoId: ytVideoId.present ? ytVideoId.value : this.ytVideoId,
    hasChords: hasChords ?? this.hasChords,
    position: position ?? this.position,
  );
  @override
  String toString() {
    return (StringBuffer('SongHeaderRow(')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('performers: $performers, ')
          ..write('tags: $tags, ')
          ..write('ytVideoId: $ytVideoId, ')
          ..write('hasChords: $hasChords, ')
          ..write('position: $position')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, title, performers, tags, ytVideoId, hasChords, position);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is i1.SongHeaderRow &&
          other.id == this.id &&
          other.title == this.title &&
          other.performers == this.performers &&
          other.tags == this.tags &&
          other.ytVideoId == this.ytVideoId &&
          other.hasChords == this.hasChords &&
          other.position == this.position);
}

class $SongHeadersView
    extends i0.ViewInfo<i1.$SongHeadersView, i1.SongHeaderRow>
    implements i0.HasResultSet {
  final String? _alias;
  @override
  final i0.GeneratedDatabase attachedDatabase;
  $SongHeadersView(this.attachedDatabase, [this._alias]);
  i1.$SongsTable get songs => i2.ReadDatabaseContainer(
    attachedDatabase,
  ).resultSet<i1.$SongsTable>('songs').createAlias('t0');
  i1.$SongIndexTable get songIndex => i2.ReadDatabaseContainer(
    attachedDatabase,
  ).resultSet<i1.$SongIndexTable>('song_index').createAlias('t1');
  @override
  List<i0.GeneratedColumn> get $columns => [
    id,
    title,
    performers,
    tags,
    ytVideoId,
    hasChords,
    position,
  ];
  @override
  String get aliasedName => _alias ?? entityName;
  @override
  String get entityName => 'song_headers';
  @override
  Map<i0.SqlDialect, String>? get createViewStatements => null;
  @override
  $SongHeadersView get asDslTable => this;
  @override
  i1.SongHeaderRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return i1.SongHeaderRow(
      id:
          attachedDatabase.typeMapping.read(
            i0.DriftSqlType.string,
            data['${effectivePrefix}id'],
          )!,
      title:
          attachedDatabase.typeMapping.read(
            i0.DriftSqlType.string,
            data['${effectivePrefix}title'],
          )!,
      performers:
          attachedDatabase.typeMapping.read(
            i0.DriftSqlType.string,
            data['${effectivePrefix}performers'],
          )!,
      tags:
          attachedDatabase.typeMapping.read(
            i0.DriftSqlType.string,
            data['${effectivePrefix}tags'],
          )!,
      ytVideoId: attachedDatabase.typeMapping.read(
        i0.DriftSqlType.string,
        data['${effectivePrefix}yt_video_id'],
      ),
      hasChords:
          attachedDatabase.typeMapping.read(
            i0.DriftSqlType.bool,
            data['${effectivePrefix}has_chords'],
          )!,
      position:
          attachedDatabase.typeMapping.read(
            i0.DriftSqlType.int,
            data['${effectivePrefix}position'],
          )!,
    );
  }

  late final i0.GeneratedColumn<String> id = i0.GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    generatedAs: i0.GeneratedAs(songs.id, false),
    type: i0.DriftSqlType.string,
  );
  late final i0.GeneratedColumn<String> title = i0.GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    generatedAs: i0.GeneratedAs(songs.title, false),
    type: i0.DriftSqlType.string,
  );
  late final i0.GeneratedColumn<String> performers = i0.GeneratedColumn<String>(
    'performers',
    aliasedName,
    false,
    generatedAs: i0.GeneratedAs(songs.performers, false),
    type: i0.DriftSqlType.string,
  );
  late final i0.GeneratedColumn<String> tags = i0.GeneratedColumn<String>(
    'tags',
    aliasedName,
    false,
    generatedAs: i0.GeneratedAs(songs.tags, false),
    type: i0.DriftSqlType.string,
  );
  late final i0.GeneratedColumn<String> ytVideoId = i0.GeneratedColumn<String>(
    'yt_video_id',
    aliasedName,
    true,
    generatedAs: i0.GeneratedAs(songs.ytVideoId, false),
    type: i0.DriftSqlType.string,
  );
  late final i0.GeneratedColumn<bool> hasChords = i0.GeneratedColumn<bool>(
    'has_chords',
    aliasedName,
    false,
    generatedAs: i0.GeneratedAs(songIndex.hasChords, false),
    type: i0.DriftSqlType.bool,
    defaultConstraints: i0.GeneratedColumn.constraintIsAlways(
      'CHECK ("has_chords" IN (0, 1))',
    ),
  );
  late final i0.GeneratedColumn<int> position = i0.GeneratedColumn<int>(
    'position',
    aliasedName,
    false,
    generatedAs: i0.GeneratedAs(songIndex.position, false),
    type: i0.DriftSqlType.int,
  );
  @override
  $SongHeadersView createAlias(String alias) {
    return $SongHeadersView(attachedDatabase, alias);
  }

  @override
  i0.Query? get query => (attachedDatabase.selectOnly(songs)..addColumns(
    $columns,
  )).join([i3.innerJoin(songIndex, songIndex.songId.equalsExp(songs.id))]);
  @override
  Set<String> get readTables => const {'songs', 'song_index'};
}

class $SongsTable extends i4.Songs with i0.TableInfo<$SongsTable, i1.SongRow> {
  @override
  final i0.GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SongsTable(this.attachedDatabase, [this._alias]);
  static const i0.VerificationMeta _idMeta = const i0.VerificationMeta('id');
  @override
  late final i0.GeneratedColumn<String> id = i0.GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: i0.DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const i0.VerificationMeta _titleMeta = const i0.VerificationMeta(
    'title',
  );
  @override
  late final i0.GeneratedColumn<String> title = i0.GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: i0.DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const i0.VerificationMeta _hidTitlesMeta = const i0.VerificationMeta(
    'hidTitles',
  );
  @override
  late final i0.GeneratedColumn<String> hidTitles = i0.GeneratedColumn<String>(
    'hid_titles',
    aliasedName,
    false,
    type: i0.DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const i0.VerificationMeta _authorsMeta = const i0.VerificationMeta(
    'authors',
  );
  @override
  late final i0.GeneratedColumn<String> authors = i0.GeneratedColumn<String>(
    'authors',
    aliasedName,
    false,
    type: i0.DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const i0.VerificationMeta _composersMeta = const i0.VerificationMeta(
    'composers',
  );
  @override
  late final i0.GeneratedColumn<String> composers = i0.GeneratedColumn<String>(
    'composers',
    aliasedName,
    false,
    type: i0.DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const i0.VerificationMeta _performersMeta = const i0.VerificationMeta(
    'performers',
  );
  @override
  late final i0.GeneratedColumn<String> performers = i0.GeneratedColumn<String>(
    'performers',
    aliasedName,
    false,
    type: i0.DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const i0.VerificationMeta _tagsMeta = const i0.VerificationMeta(
    'tags',
  );
  @override
  late final i0.GeneratedColumn<String> tags = i0.GeneratedColumn<String>(
    'tags',
    aliasedName,
    false,
    type: i0.DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const i0.VerificationMeta _originsMeta = const i0.VerificationMeta(
    'origins',
  );
  @override
  late final i0.GeneratedColumn<String> origins = i0.GeneratedColumn<String>(
    'origins',
    aliasedName,
    false,
    type: i0.DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const i0.VerificationMeta _releaseDateMeta = const i0.VerificationMeta(
    'releaseDate',
  );
  @override
  late final i0.GeneratedColumn<String> releaseDate =
      i0.GeneratedColumn<String>(
        'release_date',
        aliasedName,
        true,
        type: i0.DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const i0.VerificationMeta _showRelDateMonthMeta =
      const i0.VerificationMeta('showRelDateMonth');
  @override
  late final i0.GeneratedColumn<bool> showRelDateMonth =
      i0.GeneratedColumn<bool>(
        'show_rel_date_month',
        aliasedName,
        false,
        type: i0.DriftSqlType.bool,
        requiredDuringInsert: true,
        defaultConstraints: i0.GeneratedColumn.constraintIsAlways(
          'CHECK ("show_rel_date_month" IN (0, 1))',
        ),
      );
  static const i0.VerificationMeta _showRelDateDayMeta =
      const i0.VerificationMeta('showRelDateDay');
  @override
  late final i0.GeneratedColumn<bool> showRelDateDay = i0.GeneratedColumn<bool>(
    'show_rel_date_day',
    aliasedName,
    false,
    type: i0.DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: i0.GeneratedColumn.constraintIsAlways(
      'CHECK ("show_rel_date_day" IN (0, 1))',
    ),
  );
  static const i0.VerificationMeta _ytVideoIdMeta = const i0.VerificationMeta(
    'ytVideoId',
  );
  @override
  late final i0.GeneratedColumn<String> ytVideoId = i0.GeneratedColumn<String>(
    'yt_video_id',
    aliasedName,
    true,
    type: i0.DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const i0.VerificationMeta _contributorEmailMeta =
      const i0.VerificationMeta('contributorEmail');
  @override
  late final i0.GeneratedColumn<String> contributorEmail =
      i0.GeneratedColumn<String>(
        'contributor_email',
        aliasedName,
        true,
        type: i0.DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const i0.VerificationMeta _contributionDateMeta =
      const i0.VerificationMeta('contributionDate');
  @override
  late final i0.GeneratedColumn<String> contributionDate =
      i0.GeneratedColumn<String>(
        'contribution_date',
        aliasedName,
        true,
        type: i0.DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const i0.VerificationMeta _contributionRulesVersionMeta =
      const i0.VerificationMeta('contributionRulesVersion');
  @override
  late final i0.GeneratedColumn<String> contributionRulesVersion =
      i0.GeneratedColumn<String>(
        'contribution_rules_version',
        aliasedName,
        true,
        type: i0.DriftSqlType.string,
        requiredDuringInsert: false,
      );
  @override
  List<i0.GeneratedColumn> get $columns => [
    id,
    title,
    hidTitles,
    authors,
    composers,
    performers,
    tags,
    origins,
    releaseDate,
    showRelDateMonth,
    showRelDateDay,
    ytVideoId,
    contributorEmail,
    contributionDate,
    contributionRulesVersion,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'songs';
  @override
  i0.VerificationContext validateIntegrity(
    i0.Insertable<i1.SongRow> instance, {
    bool isInserting = false,
  }) {
    final context = i0.VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('hid_titles')) {
      context.handle(
        _hidTitlesMeta,
        hidTitles.isAcceptableOrUnknown(data['hid_titles']!, _hidTitlesMeta),
      );
    } else if (isInserting) {
      context.missing(_hidTitlesMeta);
    }
    if (data.containsKey('authors')) {
      context.handle(
        _authorsMeta,
        authors.isAcceptableOrUnknown(data['authors']!, _authorsMeta),
      );
    } else if (isInserting) {
      context.missing(_authorsMeta);
    }
    if (data.containsKey('composers')) {
      context.handle(
        _composersMeta,
        composers.isAcceptableOrUnknown(data['composers']!, _composersMeta),
      );
    } else if (isInserting) {
      context.missing(_composersMeta);
    }
    if (data.containsKey('performers')) {
      context.handle(
        _performersMeta,
        performers.isAcceptableOrUnknown(data['performers']!, _performersMeta),
      );
    } else if (isInserting) {
      context.missing(_performersMeta);
    }
    if (data.containsKey('tags')) {
      context.handle(
        _tagsMeta,
        tags.isAcceptableOrUnknown(data['tags']!, _tagsMeta),
      );
    } else if (isInserting) {
      context.missing(_tagsMeta);
    }
    if (data.containsKey('origins')) {
      context.handle(
        _originsMeta,
        origins.isAcceptableOrUnknown(data['origins']!, _originsMeta),
      );
    } else if (isInserting) {
      context.missing(_originsMeta);
    }
    if (data.containsKey('release_date')) {
      context.handle(
        _releaseDateMeta,
        releaseDate.isAcceptableOrUnknown(
          data['release_date']!,
          _releaseDateMeta,
        ),
      );
    }
    if (data.containsKey('show_rel_date_month')) {
      context.handle(
        _showRelDateMonthMeta,
        showRelDateMonth.isAcceptableOrUnknown(
          data['show_rel_date_month']!,
          _showRelDateMonthMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_showRelDateMonthMeta);
    }
    if (data.containsKey('show_rel_date_day')) {
      context.handle(
        _showRelDateDayMeta,
        showRelDateDay.isAcceptableOrUnknown(
          data['show_rel_date_day']!,
          _showRelDateDayMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_showRelDateDayMeta);
    }
    if (data.containsKey('yt_video_id')) {
      context.handle(
        _ytVideoIdMeta,
        ytVideoId.isAcceptableOrUnknown(data['yt_video_id']!, _ytVideoIdMeta),
      );
    }
    if (data.containsKey('contributor_email')) {
      context.handle(
        _contributorEmailMeta,
        contributorEmail.isAcceptableOrUnknown(
          data['contributor_email']!,
          _contributorEmailMeta,
        ),
      );
    }
    if (data.containsKey('contribution_date')) {
      context.handle(
        _contributionDateMeta,
        contributionDate.isAcceptableOrUnknown(
          data['contribution_date']!,
          _contributionDateMeta,
        ),
      );
    }
    if (data.containsKey('contribution_rules_version')) {
      context.handle(
        _contributionRulesVersionMeta,
        contributionRulesVersion.isAcceptableOrUnknown(
          data['contribution_rules_version']!,
          _contributionRulesVersionMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<i0.GeneratedColumn> get $primaryKey => {id};
  @override
  i1.SongRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return i1.SongRow(
      id:
          attachedDatabase.typeMapping.read(
            i0.DriftSqlType.string,
            data['${effectivePrefix}id'],
          )!,
      title:
          attachedDatabase.typeMapping.read(
            i0.DriftSqlType.string,
            data['${effectivePrefix}title'],
          )!,
      hidTitles:
          attachedDatabase.typeMapping.read(
            i0.DriftSqlType.string,
            data['${effectivePrefix}hid_titles'],
          )!,
      authors:
          attachedDatabase.typeMapping.read(
            i0.DriftSqlType.string,
            data['${effectivePrefix}authors'],
          )!,
      composers:
          attachedDatabase.typeMapping.read(
            i0.DriftSqlType.string,
            data['${effectivePrefix}composers'],
          )!,
      performers:
          attachedDatabase.typeMapping.read(
            i0.DriftSqlType.string,
            data['${effectivePrefix}performers'],
          )!,
      tags:
          attachedDatabase.typeMapping.read(
            i0.DriftSqlType.string,
            data['${effectivePrefix}tags'],
          )!,
      origins:
          attachedDatabase.typeMapping.read(
            i0.DriftSqlType.string,
            data['${effectivePrefix}origins'],
          )!,
      releaseDate: attachedDatabase.typeMapping.read(
        i0.DriftSqlType.string,
        data['${effectivePrefix}release_date'],
      ),
      showRelDateMonth:
          attachedDatabase.typeMapping.read(
            i0.DriftSqlType.bool,
            data['${effectivePrefix}show_rel_date_month'],
          )!,
      showRelDateDay:
          attachedDatabase.typeMapping.read(
            i0.DriftSqlType.bool,
            data['${effectivePrefix}show_rel_date_day'],
          )!,
      ytVideoId: attachedDatabase.typeMapping.read(
        i0.DriftSqlType.string,
        data['${effectivePrefix}yt_video_id'],
      ),
      contributorEmail: attachedDatabase.typeMapping.read(
        i0.DriftSqlType.string,
        data['${effectivePrefix}contributor_email'],
      ),
      contributionDate: attachedDatabase.typeMapping.read(
        i0.DriftSqlType.string,
        data['${effectivePrefix}contribution_date'],
      ),
      contributionRulesVersion: attachedDatabase.typeMapping.read(
        i0.DriftSqlType.string,
        data['${effectivePrefix}contribution_rules_version'],
      ),
    );
  }

  @override
  $SongsTable createAlias(String alias) {
    return $SongsTable(attachedDatabase, alias);
  }
}

class SongRow extends i0.DataClass implements i0.Insertable<i1.SongRow> {
  final String id;
  final String title;
  final String hidTitles;
  final String authors;
  final String composers;
  final String performers;
  final String tags;

  /// Lista pochodzeń (JSON, `SongOrigin.toJsonMap`).
  final String origins;

  /// Data jak w mapie piosenki (ISO 8601).
  final String? releaseDate;
  final bool showRelDateMonth;
  final bool showRelDateDay;
  final String? ytVideoId;
  final String? contributorEmail;

  /// ISO 8601.
  final String? contributionDate;
  final String? contributionRulesVersion;
  const SongRow({
    required this.id,
    required this.title,
    required this.hidTitles,
    required this.authors,
    required this.composers,
    required this.performers,
    required this.tags,
    required this.origins,
    this.releaseDate,
    required this.showRelDateMonth,
    required this.showRelDateDay,
    this.ytVideoId,
    this.contributorEmail,
    this.contributionDate,
    this.contributionRulesVersion,
  });
  @override
  Map<String, i0.Expression> toColumns(bool nullToAbsent) {
    final map = <String, i0.Expression>{};
    map['id'] = i0.Variable<String>(id);
    map['title'] = i0.Variable<String>(title);
    map['hid_titles'] = i0.Variable<String>(hidTitles);
    map['authors'] = i0.Variable<String>(authors);
    map['composers'] = i0.Variable<String>(composers);
    map['performers'] = i0.Variable<String>(performers);
    map['tags'] = i0.Variable<String>(tags);
    map['origins'] = i0.Variable<String>(origins);
    if (!nullToAbsent || releaseDate != null) {
      map['release_date'] = i0.Variable<String>(releaseDate);
    }
    map['show_rel_date_month'] = i0.Variable<bool>(showRelDateMonth);
    map['show_rel_date_day'] = i0.Variable<bool>(showRelDateDay);
    if (!nullToAbsent || ytVideoId != null) {
      map['yt_video_id'] = i0.Variable<String>(ytVideoId);
    }
    if (!nullToAbsent || contributorEmail != null) {
      map['contributor_email'] = i0.Variable<String>(contributorEmail);
    }
    if (!nullToAbsent || contributionDate != null) {
      map['contribution_date'] = i0.Variable<String>(contributionDate);
    }
    if (!nullToAbsent || contributionRulesVersion != null) {
      map['contribution_rules_version'] = i0.Variable<String>(
        contributionRulesVersion,
      );
    }
    return map;
  }

  i1.SongsCompanion toCompanion(bool nullToAbsent) {
    return i1.SongsCompanion(
      id: i0.Value(id),
      title: i0.Value(title),
      hidTitles: i0.Value(hidTitles),
      authors: i0.Value(authors),
      composers: i0.Value(composers),
      performers: i0.Value(performers),
      tags: i0.Value(tags),
      origins: i0.Value(origins),
      releaseDate:
          releaseDate == null && nullToAbsent
              ? const i0.Value.absent()
              : i0.Value(releaseDate),
      showRelDateMonth: i0.Value(showRelDateMonth),
      showRelDateDay: i0.Value(showRelDateDay),
      ytVideoId:
          ytVideoId == null && nullToAbsent
              ? const i0.Value.absent()
              : i0.Value(ytVideoId),
      contributorEmail:
          contributorEmail == null && nullToAbsent
              ? const i0.Value.absent()
              : i0.Value(contributorEmail),
      contributionDate:
          contributionDate == null && nullToAbsent
              ? const i0.Value.absent()
              : i0.Value(contributionDate),
      contributionRulesVersion:
          contributionRulesVersion == null && nullToAbsent
              ? const i0.Value.absent()
              : i0.Value(contributionRulesVersion),
    );
  }

  factory SongRow.fromJson(
    Map<String, dynamic> json, {
    i0.ValueSerializer? serializer,
  }) {
    serializer ??= i0.driftRuntimeOptions.defaultSerializer;
    return SongRow(
      id: serializer.fromJson<String>(json['id']),
      title: serializer.fromJson<String>(json['title']),
      hidTitles: serializer.fromJson<String>(json['hidTitles']),
      authors: serializer.fromJson<String>(json['authors']),
      composers: serializer.fromJson<String>(json['composers']),
      performers: serializer.fromJson<String>(json['performers']),
      tags: serializer.fromJson<String>(json['tags']),
      origins: serializer.fromJson<String>(json['origins']),
      releaseDate: serializer.fromJson<String?>(json['releaseDate']),
      showRelDateMonth: serializer.fromJson<bool>(json['showRelDateMonth']),
      showRelDateDay: serializer.fromJson<bool>(json['showRelDateDay']),
      ytVideoId: serializer.fromJson<String?>(json['ytVideoId']),
      contributorEmail: serializer.fromJson<String?>(json['contributorEmail']),
      contributionDate: serializer.fromJson<String?>(json['contributionDate']),
      contributionRulesVersion: serializer.fromJson<String?>(
        json['contributionRulesVersion'],
      ),
    );
  }
  @override
  Map<String, dynamic> toJson({i0.ValueSerializer? serializer}) {
    serializer ??= i0.driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'title': serializer.toJson<String>(title),
      'hidTitles': serializer.toJson<String>(hidTitles),
      'authors': serializer.toJson<String>(authors),
      'composers': serializer.toJson<String>(composers),
      'performers': serializer.toJson<String>(performers),
      'tags': serializer.toJson<String>(tags),
      'origins': serializer.toJson<String>(origins),
      'releaseDate': serializer.toJson<String?>(releaseDate),
      'showRelDateMonth': serializer.toJson<bool>(showRelDateMonth),
      'showRelDateDay': serializer.toJson<bool>(showRelDateDay),
      'ytVideoId': serializer.toJson<String?>(ytVideoId),
      'contributorEmail': serializer.toJson<String?>(contributorEmail),
      'contributionDate': serializer.toJson<String?>(contributionDate),
      'contributionRulesVersion': serializer.toJson<String?>(
        contributionRulesVersion,
      ),
    };
  }

  i1.SongRow copyWith({
    String? id,
    String? title,
    String? hidTitles,
    String? authors,
    String? composers,
    String? performers,
    String? tags,
    String? origins,
    i0.Value<String?> releaseDate = const i0.Value.absent(),
    bool? showRelDateMonth,
    bool? showRelDateDay,
    i0.Value<String?> ytVideoId = const i0.Value.absent(),
    i0.Value<String?> contributorEmail = const i0.Value.absent(),
    i0.Value<String?> contributionDate = const i0.Value.absent(),
    i0.Value<String?> contributionRulesVersion = const i0.Value.absent(),
  }) => i1.SongRow(
    id: id ?? this.id,
    title: title ?? this.title,
    hidTitles: hidTitles ?? this.hidTitles,
    authors: authors ?? this.authors,
    composers: composers ?? this.composers,
    performers: performers ?? this.performers,
    tags: tags ?? this.tags,
    origins: origins ?? this.origins,
    releaseDate: releaseDate.present ? releaseDate.value : this.releaseDate,
    showRelDateMonth: showRelDateMonth ?? this.showRelDateMonth,
    showRelDateDay: showRelDateDay ?? this.showRelDateDay,
    ytVideoId: ytVideoId.present ? ytVideoId.value : this.ytVideoId,
    contributorEmail:
        contributorEmail.present
            ? contributorEmail.value
            : this.contributorEmail,
    contributionDate:
        contributionDate.present
            ? contributionDate.value
            : this.contributionDate,
    contributionRulesVersion:
        contributionRulesVersion.present
            ? contributionRulesVersion.value
            : this.contributionRulesVersion,
  );
  SongRow copyWithCompanion(i1.SongsCompanion data) {
    return SongRow(
      id: data.id.present ? data.id.value : this.id,
      title: data.title.present ? data.title.value : this.title,
      hidTitles: data.hidTitles.present ? data.hidTitles.value : this.hidTitles,
      authors: data.authors.present ? data.authors.value : this.authors,
      composers: data.composers.present ? data.composers.value : this.composers,
      performers:
          data.performers.present ? data.performers.value : this.performers,
      tags: data.tags.present ? data.tags.value : this.tags,
      origins: data.origins.present ? data.origins.value : this.origins,
      releaseDate:
          data.releaseDate.present ? data.releaseDate.value : this.releaseDate,
      showRelDateMonth:
          data.showRelDateMonth.present
              ? data.showRelDateMonth.value
              : this.showRelDateMonth,
      showRelDateDay:
          data.showRelDateDay.present
              ? data.showRelDateDay.value
              : this.showRelDateDay,
      ytVideoId: data.ytVideoId.present ? data.ytVideoId.value : this.ytVideoId,
      contributorEmail:
          data.contributorEmail.present
              ? data.contributorEmail.value
              : this.contributorEmail,
      contributionDate:
          data.contributionDate.present
              ? data.contributionDate.value
              : this.contributionDate,
      contributionRulesVersion:
          data.contributionRulesVersion.present
              ? data.contributionRulesVersion.value
              : this.contributionRulesVersion,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SongRow(')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('hidTitles: $hidTitles, ')
          ..write('authors: $authors, ')
          ..write('composers: $composers, ')
          ..write('performers: $performers, ')
          ..write('tags: $tags, ')
          ..write('origins: $origins, ')
          ..write('releaseDate: $releaseDate, ')
          ..write('showRelDateMonth: $showRelDateMonth, ')
          ..write('showRelDateDay: $showRelDateDay, ')
          ..write('ytVideoId: $ytVideoId, ')
          ..write('contributorEmail: $contributorEmail, ')
          ..write('contributionDate: $contributionDate, ')
          ..write('contributionRulesVersion: $contributionRulesVersion')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    title,
    hidTitles,
    authors,
    composers,
    performers,
    tags,
    origins,
    releaseDate,
    showRelDateMonth,
    showRelDateDay,
    ytVideoId,
    contributorEmail,
    contributionDate,
    contributionRulesVersion,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is i1.SongRow &&
          other.id == this.id &&
          other.title == this.title &&
          other.hidTitles == this.hidTitles &&
          other.authors == this.authors &&
          other.composers == this.composers &&
          other.performers == this.performers &&
          other.tags == this.tags &&
          other.origins == this.origins &&
          other.releaseDate == this.releaseDate &&
          other.showRelDateMonth == this.showRelDateMonth &&
          other.showRelDateDay == this.showRelDateDay &&
          other.ytVideoId == this.ytVideoId &&
          other.contributorEmail == this.contributorEmail &&
          other.contributionDate == this.contributionDate &&
          other.contributionRulesVersion == this.contributionRulesVersion);
}

class SongsCompanion extends i0.UpdateCompanion<i1.SongRow> {
  final i0.Value<String> id;
  final i0.Value<String> title;
  final i0.Value<String> hidTitles;
  final i0.Value<String> authors;
  final i0.Value<String> composers;
  final i0.Value<String> performers;
  final i0.Value<String> tags;
  final i0.Value<String> origins;
  final i0.Value<String?> releaseDate;
  final i0.Value<bool> showRelDateMonth;
  final i0.Value<bool> showRelDateDay;
  final i0.Value<String?> ytVideoId;
  final i0.Value<String?> contributorEmail;
  final i0.Value<String?> contributionDate;
  final i0.Value<String?> contributionRulesVersion;
  final i0.Value<int> rowid;
  const SongsCompanion({
    this.id = const i0.Value.absent(),
    this.title = const i0.Value.absent(),
    this.hidTitles = const i0.Value.absent(),
    this.authors = const i0.Value.absent(),
    this.composers = const i0.Value.absent(),
    this.performers = const i0.Value.absent(),
    this.tags = const i0.Value.absent(),
    this.origins = const i0.Value.absent(),
    this.releaseDate = const i0.Value.absent(),
    this.showRelDateMonth = const i0.Value.absent(),
    this.showRelDateDay = const i0.Value.absent(),
    this.ytVideoId = const i0.Value.absent(),
    this.contributorEmail = const i0.Value.absent(),
    this.contributionDate = const i0.Value.absent(),
    this.contributionRulesVersion = const i0.Value.absent(),
    this.rowid = const i0.Value.absent(),
  });
  SongsCompanion.insert({
    required String id,
    required String title,
    required String hidTitles,
    required String authors,
    required String composers,
    required String performers,
    required String tags,
    required String origins,
    this.releaseDate = const i0.Value.absent(),
    required bool showRelDateMonth,
    required bool showRelDateDay,
    this.ytVideoId = const i0.Value.absent(),
    this.contributorEmail = const i0.Value.absent(),
    this.contributionDate = const i0.Value.absent(),
    this.contributionRulesVersion = const i0.Value.absent(),
    this.rowid = const i0.Value.absent(),
  }) : id = i0.Value(id),
       title = i0.Value(title),
       hidTitles = i0.Value(hidTitles),
       authors = i0.Value(authors),
       composers = i0.Value(composers),
       performers = i0.Value(performers),
       tags = i0.Value(tags),
       origins = i0.Value(origins),
       showRelDateMonth = i0.Value(showRelDateMonth),
       showRelDateDay = i0.Value(showRelDateDay);
  static i0.Insertable<i1.SongRow> custom({
    i0.Expression<String>? id,
    i0.Expression<String>? title,
    i0.Expression<String>? hidTitles,
    i0.Expression<String>? authors,
    i0.Expression<String>? composers,
    i0.Expression<String>? performers,
    i0.Expression<String>? tags,
    i0.Expression<String>? origins,
    i0.Expression<String>? releaseDate,
    i0.Expression<bool>? showRelDateMonth,
    i0.Expression<bool>? showRelDateDay,
    i0.Expression<String>? ytVideoId,
    i0.Expression<String>? contributorEmail,
    i0.Expression<String>? contributionDate,
    i0.Expression<String>? contributionRulesVersion,
    i0.Expression<int>? rowid,
  }) {
    return i0.RawValuesInsertable({
      if (id != null) 'id': id,
      if (title != null) 'title': title,
      if (hidTitles != null) 'hid_titles': hidTitles,
      if (authors != null) 'authors': authors,
      if (composers != null) 'composers': composers,
      if (performers != null) 'performers': performers,
      if (tags != null) 'tags': tags,
      if (origins != null) 'origins': origins,
      if (releaseDate != null) 'release_date': releaseDate,
      if (showRelDateMonth != null) 'show_rel_date_month': showRelDateMonth,
      if (showRelDateDay != null) 'show_rel_date_day': showRelDateDay,
      if (ytVideoId != null) 'yt_video_id': ytVideoId,
      if (contributorEmail != null) 'contributor_email': contributorEmail,
      if (contributionDate != null) 'contribution_date': contributionDate,
      if (contributionRulesVersion != null)
        'contribution_rules_version': contributionRulesVersion,
      if (rowid != null) 'rowid': rowid,
    });
  }

  i1.SongsCompanion copyWith({
    i0.Value<String>? id,
    i0.Value<String>? title,
    i0.Value<String>? hidTitles,
    i0.Value<String>? authors,
    i0.Value<String>? composers,
    i0.Value<String>? performers,
    i0.Value<String>? tags,
    i0.Value<String>? origins,
    i0.Value<String?>? releaseDate,
    i0.Value<bool>? showRelDateMonth,
    i0.Value<bool>? showRelDateDay,
    i0.Value<String?>? ytVideoId,
    i0.Value<String?>? contributorEmail,
    i0.Value<String?>? contributionDate,
    i0.Value<String?>? contributionRulesVersion,
    i0.Value<int>? rowid,
  }) {
    return i1.SongsCompanion(
      id: id ?? this.id,
      title: title ?? this.title,
      hidTitles: hidTitles ?? this.hidTitles,
      authors: authors ?? this.authors,
      composers: composers ?? this.composers,
      performers: performers ?? this.performers,
      tags: tags ?? this.tags,
      origins: origins ?? this.origins,
      releaseDate: releaseDate ?? this.releaseDate,
      showRelDateMonth: showRelDateMonth ?? this.showRelDateMonth,
      showRelDateDay: showRelDateDay ?? this.showRelDateDay,
      ytVideoId: ytVideoId ?? this.ytVideoId,
      contributorEmail: contributorEmail ?? this.contributorEmail,
      contributionDate: contributionDate ?? this.contributionDate,
      contributionRulesVersion:
          contributionRulesVersion ?? this.contributionRulesVersion,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, i0.Expression> toColumns(bool nullToAbsent) {
    final map = <String, i0.Expression>{};
    if (id.present) {
      map['id'] = i0.Variable<String>(id.value);
    }
    if (title.present) {
      map['title'] = i0.Variable<String>(title.value);
    }
    if (hidTitles.present) {
      map['hid_titles'] = i0.Variable<String>(hidTitles.value);
    }
    if (authors.present) {
      map['authors'] = i0.Variable<String>(authors.value);
    }
    if (composers.present) {
      map['composers'] = i0.Variable<String>(composers.value);
    }
    if (performers.present) {
      map['performers'] = i0.Variable<String>(performers.value);
    }
    if (tags.present) {
      map['tags'] = i0.Variable<String>(tags.value);
    }
    if (origins.present) {
      map['origins'] = i0.Variable<String>(origins.value);
    }
    if (releaseDate.present) {
      map['release_date'] = i0.Variable<String>(releaseDate.value);
    }
    if (showRelDateMonth.present) {
      map['show_rel_date_month'] = i0.Variable<bool>(showRelDateMonth.value);
    }
    if (showRelDateDay.present) {
      map['show_rel_date_day'] = i0.Variable<bool>(showRelDateDay.value);
    }
    if (ytVideoId.present) {
      map['yt_video_id'] = i0.Variable<String>(ytVideoId.value);
    }
    if (contributorEmail.present) {
      map['contributor_email'] = i0.Variable<String>(contributorEmail.value);
    }
    if (contributionDate.present) {
      map['contribution_date'] = i0.Variable<String>(contributionDate.value);
    }
    if (contributionRulesVersion.present) {
      map['contribution_rules_version'] = i0.Variable<String>(
        contributionRulesVersion.value,
      );
    }
    if (rowid.present) {
      map['rowid'] = i0.Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SongsCompanion(')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('hidTitles: $hidTitles, ')
          ..write('authors: $authors, ')
          ..write('composers: $composers, ')
          ..write('performers: $performers, ')
          ..write('tags: $tags, ')
          ..write('origins: $origins, ')
          ..write('releaseDate: $releaseDate, ')
          ..write('showRelDateMonth: $showRelDateMonth, ')
          ..write('showRelDateDay: $showRelDateDay, ')
          ..write('ytVideoId: $ytVideoId, ')
          ..write('contributorEmail: $contributorEmail, ')
          ..write('contributionDate: $contributionDate, ')
          ..write('contributionRulesVersion: $contributionRulesVersion, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SongIndexTable extends i4.SongIndex
    with i0.TableInfo<$SongIndexTable, i1.SongIndexRow> {
  @override
  final i0.GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SongIndexTable(this.attachedDatabase, [this._alias]);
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
  static const i0.VerificationMeta _positionMeta = const i0.VerificationMeta(
    'position',
  );
  @override
  late final i0.GeneratedColumn<int> position = i0.GeneratedColumn<int>(
    'position',
    aliasedName,
    false,
    type: i0.DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const i0.VerificationMeta _hasChordsMeta = const i0.VerificationMeta(
    'hasChords',
  );
  @override
  late final i0.GeneratedColumn<bool> hasChords = i0.GeneratedColumn<bool>(
    'has_chords',
    aliasedName,
    false,
    type: i0.DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: i0.GeneratedColumn.constraintIsAlways(
      'CHECK ("has_chords" IN (0, 1))',
    ),
  );
  @override
  List<i0.GeneratedColumn> get $columns => [songId, position, hasChords];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'song_index';
  @override
  i0.VerificationContext validateIntegrity(
    i0.Insertable<i1.SongIndexRow> instance, {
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
    if (data.containsKey('position')) {
      context.handle(
        _positionMeta,
        position.isAcceptableOrUnknown(data['position']!, _positionMeta),
      );
    } else if (isInserting) {
      context.missing(_positionMeta);
    }
    if (data.containsKey('has_chords')) {
      context.handle(
        _hasChordsMeta,
        hasChords.isAcceptableOrUnknown(data['has_chords']!, _hasChordsMeta),
      );
    } else if (isInserting) {
      context.missing(_hasChordsMeta);
    }
    return context;
  }

  @override
  Set<i0.GeneratedColumn> get $primaryKey => {songId};
  @override
  i1.SongIndexRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return i1.SongIndexRow(
      songId:
          attachedDatabase.typeMapping.read(
            i0.DriftSqlType.string,
            data['${effectivePrefix}song_id'],
          )!,
      position:
          attachedDatabase.typeMapping.read(
            i0.DriftSqlType.int,
            data['${effectivePrefix}position'],
          )!,
      hasChords:
          attachedDatabase.typeMapping.read(
            i0.DriftSqlType.bool,
            data['${effectivePrefix}has_chords'],
          )!,
    );
  }

  @override
  $SongIndexTable createAlias(String alias) {
    return $SongIndexTable(attachedDatabase, alias);
  }

  @override
  bool get withoutRowId => true;
}

class SongIndexRow extends i0.DataClass
    implements i0.Insertable<i1.SongIndexRow> {
  final String songId;

  /// Miejsce w puli — kolejność śpiewnika (z tytułów).
  final int position;

  /// `SongText.hasChords` — liczone w Dart, ta sama reguła w apce i w bazie.
  final bool hasChords;
  const SongIndexRow({
    required this.songId,
    required this.position,
    required this.hasChords,
  });
  @override
  Map<String, i0.Expression> toColumns(bool nullToAbsent) {
    final map = <String, i0.Expression>{};
    map['song_id'] = i0.Variable<String>(songId);
    map['position'] = i0.Variable<int>(position);
    map['has_chords'] = i0.Variable<bool>(hasChords);
    return map;
  }

  i1.SongIndexCompanion toCompanion(bool nullToAbsent) {
    return i1.SongIndexCompanion(
      songId: i0.Value(songId),
      position: i0.Value(position),
      hasChords: i0.Value(hasChords),
    );
  }

  factory SongIndexRow.fromJson(
    Map<String, dynamic> json, {
    i0.ValueSerializer? serializer,
  }) {
    serializer ??= i0.driftRuntimeOptions.defaultSerializer;
    return SongIndexRow(
      songId: serializer.fromJson<String>(json['songId']),
      position: serializer.fromJson<int>(json['position']),
      hasChords: serializer.fromJson<bool>(json['hasChords']),
    );
  }
  @override
  Map<String, dynamic> toJson({i0.ValueSerializer? serializer}) {
    serializer ??= i0.driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'songId': serializer.toJson<String>(songId),
      'position': serializer.toJson<int>(position),
      'hasChords': serializer.toJson<bool>(hasChords),
    };
  }

  i1.SongIndexRow copyWith({String? songId, int? position, bool? hasChords}) =>
      i1.SongIndexRow(
        songId: songId ?? this.songId,
        position: position ?? this.position,
        hasChords: hasChords ?? this.hasChords,
      );
  SongIndexRow copyWithCompanion(i1.SongIndexCompanion data) {
    return SongIndexRow(
      songId: data.songId.present ? data.songId.value : this.songId,
      position: data.position.present ? data.position.value : this.position,
      hasChords: data.hasChords.present ? data.hasChords.value : this.hasChords,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SongIndexRow(')
          ..write('songId: $songId, ')
          ..write('position: $position, ')
          ..write('hasChords: $hasChords')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(songId, position, hasChords);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is i1.SongIndexRow &&
          other.songId == this.songId &&
          other.position == this.position &&
          other.hasChords == this.hasChords);
}

class SongIndexCompanion extends i0.UpdateCompanion<i1.SongIndexRow> {
  final i0.Value<String> songId;
  final i0.Value<int> position;
  final i0.Value<bool> hasChords;
  const SongIndexCompanion({
    this.songId = const i0.Value.absent(),
    this.position = const i0.Value.absent(),
    this.hasChords = const i0.Value.absent(),
  });
  SongIndexCompanion.insert({
    required String songId,
    required int position,
    required bool hasChords,
  }) : songId = i0.Value(songId),
       position = i0.Value(position),
       hasChords = i0.Value(hasChords);
  static i0.Insertable<i1.SongIndexRow> custom({
    i0.Expression<String>? songId,
    i0.Expression<int>? position,
    i0.Expression<bool>? hasChords,
  }) {
    return i0.RawValuesInsertable({
      if (songId != null) 'song_id': songId,
      if (position != null) 'position': position,
      if (hasChords != null) 'has_chords': hasChords,
    });
  }

  i1.SongIndexCompanion copyWith({
    i0.Value<String>? songId,
    i0.Value<int>? position,
    i0.Value<bool>? hasChords,
  }) {
    return i1.SongIndexCompanion(
      songId: songId ?? this.songId,
      position: position ?? this.position,
      hasChords: hasChords ?? this.hasChords,
    );
  }

  @override
  Map<String, i0.Expression> toColumns(bool nullToAbsent) {
    final map = <String, i0.Expression>{};
    if (songId.present) {
      map['song_id'] = i0.Variable<String>(songId.value);
    }
    if (position.present) {
      map['position'] = i0.Variable<int>(position.value);
    }
    if (hasChords.present) {
      map['has_chords'] = i0.Variable<bool>(hasChords.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SongIndexCompanion(')
          ..write('songId: $songId, ')
          ..write('position: $position, ')
          ..write('hasChords: $hasChords')
          ..write(')'))
        .toString();
  }
}

mixin $SongTablesMixin on i0.DatabaseAccessor<i5.GeneratedDatabase> {
  i1.$SongsTable get songs => i2.ReadDatabaseContainer(
    attachedDatabase,
  ).resultSet<i1.$SongsTable>('songs');
  i1.$SongIndexTable get songIndex => i2.ReadDatabaseContainer(
    attachedDatabase,
  ).resultSet<i1.$SongIndexTable>('song_index');
  i1.$SongPartsTable get songParts => i2.ReadDatabaseContainer(
    attachedDatabase,
  ).resultSet<i1.$SongPartsTable>('song_parts');
  i1.$SongContributorsTable get songContributors => i2.ReadDatabaseContainer(
    attachedDatabase,
  ).resultSet<i1.$SongContributorsTable>('song_contributors');
  i1.$SongHeadersView get songHeaders => i2.ReadDatabaseContainer(
    attachedDatabase,
  ).resultSet<i1.$SongHeadersView>('song_headers');
  SongTablesManager get managers => SongTablesManager(this);
}

class SongTablesManager {
  final $SongTablesMixin _db;
  SongTablesManager(this._db);
  i1.$$SongsTableTableManager get songs =>
      i1.$$SongsTableTableManager(_db.attachedDatabase, _db.songs);
  i1.$$SongIndexTableTableManager get songIndex =>
      i1.$$SongIndexTableTableManager(_db.attachedDatabase, _db.songIndex);
  i1.$$SongPartsTableTableManager get songParts =>
      i1.$$SongPartsTableTableManager(_db.attachedDatabase, _db.songParts);
  i1.$$SongContributorsTableTableManager get songContributors =>
      i1.$$SongContributorsTableTableManager(
        _db.attachedDatabase,
        _db.songContributors,
      );
}

class $SongPartsTable extends i4.SongParts
    with i0.TableInfo<$SongPartsTable, i1.SongPartRow> {
  @override
  final i0.GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SongPartsTable(this.attachedDatabase, [this._alias]);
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
  static const i0.VerificationMeta _positionMeta = const i0.VerificationMeta(
    'position',
  );
  @override
  late final i0.GeneratedColumn<int> position = i0.GeneratedColumn<int>(
    'position',
    aliasedName,
    false,
    type: i0.DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  late final i0.GeneratedColumnWithTypeConverter<i4.SongPartKind, String> kind =
      i0.GeneratedColumn<String>(
        'kind',
        aliasedName,
        false,
        type: i0.DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<i4.SongPartKind>(i1.$SongPartsTable.$converterkind);
  static const i0.VerificationMeta _partTextMeta = const i0.VerificationMeta(
    'partText',
  );
  @override
  late final i0.GeneratedColumn<String> partText = i0.GeneratedColumn<String>(
    'text',
    aliasedName,
    true,
    type: i0.DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const i0.VerificationMeta _chordsMeta = const i0.VerificationMeta(
    'chords',
  );
  @override
  late final i0.GeneratedColumn<String> chords = i0.GeneratedColumn<String>(
    'chords',
    aliasedName,
    true,
    type: i0.DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const i0.VerificationMeta _shiftMeta = const i0.VerificationMeta(
    'shift',
  );
  @override
  late final i0.GeneratedColumn<bool> shift = i0.GeneratedColumn<bool>(
    'shift',
    aliasedName,
    true,
    type: i0.DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: i0.GeneratedColumn.constraintIsAlways(
      'CHECK ("shift" IN (0, 1))',
    ),
  );
  static const i0.VerificationMeta _timesMeta = const i0.VerificationMeta(
    'times',
  );
  @override
  late final i0.GeneratedColumn<int> times = i0.GeneratedColumn<int>(
    'times',
    aliasedName,
    true,
    type: i0.DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<i0.GeneratedColumn> get $columns => [
    songId,
    position,
    kind,
    partText,
    chords,
    shift,
    times,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'song_parts';
  @override
  i0.VerificationContext validateIntegrity(
    i0.Insertable<i1.SongPartRow> instance, {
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
    if (data.containsKey('position')) {
      context.handle(
        _positionMeta,
        position.isAcceptableOrUnknown(data['position']!, _positionMeta),
      );
    } else if (isInserting) {
      context.missing(_positionMeta);
    }
    if (data.containsKey('text')) {
      context.handle(
        _partTextMeta,
        partText.isAcceptableOrUnknown(data['text']!, _partTextMeta),
      );
    }
    if (data.containsKey('chords')) {
      context.handle(
        _chordsMeta,
        chords.isAcceptableOrUnknown(data['chords']!, _chordsMeta),
      );
    }
    if (data.containsKey('shift')) {
      context.handle(
        _shiftMeta,
        shift.isAcceptableOrUnknown(data['shift']!, _shiftMeta),
      );
    }
    if (data.containsKey('times')) {
      context.handle(
        _timesMeta,
        times.isAcceptableOrUnknown(data['times']!, _timesMeta),
      );
    }
    return context;
  }

  @override
  Set<i0.GeneratedColumn> get $primaryKey => {songId, position};
  @override
  i1.SongPartRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return i1.SongPartRow(
      songId:
          attachedDatabase.typeMapping.read(
            i0.DriftSqlType.string,
            data['${effectivePrefix}song_id'],
          )!,
      position:
          attachedDatabase.typeMapping.read(
            i0.DriftSqlType.int,
            data['${effectivePrefix}position'],
          )!,
      kind: i1.$SongPartsTable.$converterkind.fromSql(
        attachedDatabase.typeMapping.read(
          i0.DriftSqlType.string,
          data['${effectivePrefix}kind'],
        )!,
      ),
      partText: attachedDatabase.typeMapping.read(
        i0.DriftSqlType.string,
        data['${effectivePrefix}text'],
      ),
      chords: attachedDatabase.typeMapping.read(
        i0.DriftSqlType.string,
        data['${effectivePrefix}chords'],
      ),
      shift: attachedDatabase.typeMapping.read(
        i0.DriftSqlType.bool,
        data['${effectivePrefix}shift'],
      ),
      times: attachedDatabase.typeMapping.read(
        i0.DriftSqlType.int,
        data['${effectivePrefix}times'],
      ),
    );
  }

  @override
  $SongPartsTable createAlias(String alias) {
    return $SongPartsTable(attachedDatabase, alias);
  }

  static i0.JsonTypeConverter2<i4.SongPartKind, String, String> $converterkind =
      const i0.EnumNameConverter<i4.SongPartKind>(i4.SongPartKind.values);
  @override
  bool get withoutRowId => true;
}

class SongPartRow extends i0.DataClass
    implements i0.Insertable<i1.SongPartRow> {
  final String songId;

  /// Kolejność w piosence.
  final int position;
  final i4.SongPartKind kind;
  final String? partText;
  final String? chords;
  final bool? shift;

  /// Tylko przy powtórzeniu refrenu.
  final int? times;
  const SongPartRow({
    required this.songId,
    required this.position,
    required this.kind,
    this.partText,
    this.chords,
    this.shift,
    this.times,
  });
  @override
  Map<String, i0.Expression> toColumns(bool nullToAbsent) {
    final map = <String, i0.Expression>{};
    map['song_id'] = i0.Variable<String>(songId);
    map['position'] = i0.Variable<int>(position);
    {
      map['kind'] = i0.Variable<String>(
        i1.$SongPartsTable.$converterkind.toSql(kind),
      );
    }
    if (!nullToAbsent || partText != null) {
      map['text'] = i0.Variable<String>(partText);
    }
    if (!nullToAbsent || chords != null) {
      map['chords'] = i0.Variable<String>(chords);
    }
    if (!nullToAbsent || shift != null) {
      map['shift'] = i0.Variable<bool>(shift);
    }
    if (!nullToAbsent || times != null) {
      map['times'] = i0.Variable<int>(times);
    }
    return map;
  }

  i1.SongPartsCompanion toCompanion(bool nullToAbsent) {
    return i1.SongPartsCompanion(
      songId: i0.Value(songId),
      position: i0.Value(position),
      kind: i0.Value(kind),
      partText:
          partText == null && nullToAbsent
              ? const i0.Value.absent()
              : i0.Value(partText),
      chords:
          chords == null && nullToAbsent
              ? const i0.Value.absent()
              : i0.Value(chords),
      shift:
          shift == null && nullToAbsent
              ? const i0.Value.absent()
              : i0.Value(shift),
      times:
          times == null && nullToAbsent
              ? const i0.Value.absent()
              : i0.Value(times),
    );
  }

  factory SongPartRow.fromJson(
    Map<String, dynamic> json, {
    i0.ValueSerializer? serializer,
  }) {
    serializer ??= i0.driftRuntimeOptions.defaultSerializer;
    return SongPartRow(
      songId: serializer.fromJson<String>(json['songId']),
      position: serializer.fromJson<int>(json['position']),
      kind: i1.$SongPartsTable.$converterkind.fromJson(
        serializer.fromJson<String>(json['kind']),
      ),
      partText: serializer.fromJson<String?>(json['partText']),
      chords: serializer.fromJson<String?>(json['chords']),
      shift: serializer.fromJson<bool?>(json['shift']),
      times: serializer.fromJson<int?>(json['times']),
    );
  }
  @override
  Map<String, dynamic> toJson({i0.ValueSerializer? serializer}) {
    serializer ??= i0.driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'songId': serializer.toJson<String>(songId),
      'position': serializer.toJson<int>(position),
      'kind': serializer.toJson<String>(
        i1.$SongPartsTable.$converterkind.toJson(kind),
      ),
      'partText': serializer.toJson<String?>(partText),
      'chords': serializer.toJson<String?>(chords),
      'shift': serializer.toJson<bool?>(shift),
      'times': serializer.toJson<int?>(times),
    };
  }

  i1.SongPartRow copyWith({
    String? songId,
    int? position,
    i4.SongPartKind? kind,
    i0.Value<String?> partText = const i0.Value.absent(),
    i0.Value<String?> chords = const i0.Value.absent(),
    i0.Value<bool?> shift = const i0.Value.absent(),
    i0.Value<int?> times = const i0.Value.absent(),
  }) => i1.SongPartRow(
    songId: songId ?? this.songId,
    position: position ?? this.position,
    kind: kind ?? this.kind,
    partText: partText.present ? partText.value : this.partText,
    chords: chords.present ? chords.value : this.chords,
    shift: shift.present ? shift.value : this.shift,
    times: times.present ? times.value : this.times,
  );
  SongPartRow copyWithCompanion(i1.SongPartsCompanion data) {
    return SongPartRow(
      songId: data.songId.present ? data.songId.value : this.songId,
      position: data.position.present ? data.position.value : this.position,
      kind: data.kind.present ? data.kind.value : this.kind,
      partText: data.partText.present ? data.partText.value : this.partText,
      chords: data.chords.present ? data.chords.value : this.chords,
      shift: data.shift.present ? data.shift.value : this.shift,
      times: data.times.present ? data.times.value : this.times,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SongPartRow(')
          ..write('songId: $songId, ')
          ..write('position: $position, ')
          ..write('kind: $kind, ')
          ..write('partText: $partText, ')
          ..write('chords: $chords, ')
          ..write('shift: $shift, ')
          ..write('times: $times')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(songId, position, kind, partText, chords, shift, times);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is i1.SongPartRow &&
          other.songId == this.songId &&
          other.position == this.position &&
          other.kind == this.kind &&
          other.partText == this.partText &&
          other.chords == this.chords &&
          other.shift == this.shift &&
          other.times == this.times);
}

class SongPartsCompanion extends i0.UpdateCompanion<i1.SongPartRow> {
  final i0.Value<String> songId;
  final i0.Value<int> position;
  final i0.Value<i4.SongPartKind> kind;
  final i0.Value<String?> partText;
  final i0.Value<String?> chords;
  final i0.Value<bool?> shift;
  final i0.Value<int?> times;
  const SongPartsCompanion({
    this.songId = const i0.Value.absent(),
    this.position = const i0.Value.absent(),
    this.kind = const i0.Value.absent(),
    this.partText = const i0.Value.absent(),
    this.chords = const i0.Value.absent(),
    this.shift = const i0.Value.absent(),
    this.times = const i0.Value.absent(),
  });
  SongPartsCompanion.insert({
    required String songId,
    required int position,
    required i4.SongPartKind kind,
    this.partText = const i0.Value.absent(),
    this.chords = const i0.Value.absent(),
    this.shift = const i0.Value.absent(),
    this.times = const i0.Value.absent(),
  }) : songId = i0.Value(songId),
       position = i0.Value(position),
       kind = i0.Value(kind);
  static i0.Insertable<i1.SongPartRow> custom({
    i0.Expression<String>? songId,
    i0.Expression<int>? position,
    i0.Expression<String>? kind,
    i0.Expression<String>? partText,
    i0.Expression<String>? chords,
    i0.Expression<bool>? shift,
    i0.Expression<int>? times,
  }) {
    return i0.RawValuesInsertable({
      if (songId != null) 'song_id': songId,
      if (position != null) 'position': position,
      if (kind != null) 'kind': kind,
      if (partText != null) 'text': partText,
      if (chords != null) 'chords': chords,
      if (shift != null) 'shift': shift,
      if (times != null) 'times': times,
    });
  }

  i1.SongPartsCompanion copyWith({
    i0.Value<String>? songId,
    i0.Value<int>? position,
    i0.Value<i4.SongPartKind>? kind,
    i0.Value<String?>? partText,
    i0.Value<String?>? chords,
    i0.Value<bool?>? shift,
    i0.Value<int?>? times,
  }) {
    return i1.SongPartsCompanion(
      songId: songId ?? this.songId,
      position: position ?? this.position,
      kind: kind ?? this.kind,
      partText: partText ?? this.partText,
      chords: chords ?? this.chords,
      shift: shift ?? this.shift,
      times: times ?? this.times,
    );
  }

  @override
  Map<String, i0.Expression> toColumns(bool nullToAbsent) {
    final map = <String, i0.Expression>{};
    if (songId.present) {
      map['song_id'] = i0.Variable<String>(songId.value);
    }
    if (position.present) {
      map['position'] = i0.Variable<int>(position.value);
    }
    if (kind.present) {
      map['kind'] = i0.Variable<String>(
        i1.$SongPartsTable.$converterkind.toSql(kind.value),
      );
    }
    if (partText.present) {
      map['text'] = i0.Variable<String>(partText.value);
    }
    if (chords.present) {
      map['chords'] = i0.Variable<String>(chords.value);
    }
    if (shift.present) {
      map['shift'] = i0.Variable<bool>(shift.value);
    }
    if (times.present) {
      map['times'] = i0.Variable<int>(times.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SongPartsCompanion(')
          ..write('songId: $songId, ')
          ..write('position: $position, ')
          ..write('kind: $kind, ')
          ..write('partText: $partText, ')
          ..write('chords: $chords, ')
          ..write('shift: $shift, ')
          ..write('times: $times')
          ..write(')'))
        .toString();
  }
}

class $SongContributorsTable extends i4.SongContributors
    with i0.TableInfo<$SongContributorsTable, i1.SongContributorRow> {
  @override
  final i0.GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SongContributorsTable(this.attachedDatabase, [this._alias]);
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
  static const i0.VerificationMeta _positionMeta = const i0.VerificationMeta(
    'position',
  );
  @override
  late final i0.GeneratedColumn<int> position = i0.GeneratedColumn<int>(
    'position',
    aliasedName,
    false,
    type: i0.DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const i0.VerificationMeta _emailRefMeta = const i0.VerificationMeta(
    'emailRef',
  );
  @override
  late final i0.GeneratedColumn<String> emailRef = i0.GeneratedColumn<String>(
    'email_ref',
    aliasedName,
    true,
    type: i0.DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const i0.VerificationMeta _userKeyRefMeta = const i0.VerificationMeta(
    'userKeyRef',
  );
  @override
  late final i0.GeneratedColumn<String> userKeyRef = i0.GeneratedColumn<String>(
    'user_key_ref',
    aliasedName,
    true,
    type: i0.DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const i0.VerificationMeta _personMeta = const i0.VerificationMeta(
    'person',
  );
  @override
  late final i0.GeneratedColumn<String> person = i0.GeneratedColumn<String>(
    'person',
    aliasedName,
    true,
    type: i0.DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<i0.GeneratedColumn> get $columns => [
    songId,
    position,
    emailRef,
    userKeyRef,
    person,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'song_contributors';
  @override
  i0.VerificationContext validateIntegrity(
    i0.Insertable<i1.SongContributorRow> instance, {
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
    if (data.containsKey('position')) {
      context.handle(
        _positionMeta,
        position.isAcceptableOrUnknown(data['position']!, _positionMeta),
      );
    } else if (isInserting) {
      context.missing(_positionMeta);
    }
    if (data.containsKey('email_ref')) {
      context.handle(
        _emailRefMeta,
        emailRef.isAcceptableOrUnknown(data['email_ref']!, _emailRefMeta),
      );
    }
    if (data.containsKey('user_key_ref')) {
      context.handle(
        _userKeyRefMeta,
        userKeyRef.isAcceptableOrUnknown(
          data['user_key_ref']!,
          _userKeyRefMeta,
        ),
      );
    }
    if (data.containsKey('person')) {
      context.handle(
        _personMeta,
        person.isAcceptableOrUnknown(data['person']!, _personMeta),
      );
    }
    return context;
  }

  @override
  Set<i0.GeneratedColumn> get $primaryKey => {songId, position};
  @override
  i1.SongContributorRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return i1.SongContributorRow(
      songId:
          attachedDatabase.typeMapping.read(
            i0.DriftSqlType.string,
            data['${effectivePrefix}song_id'],
          )!,
      position:
          attachedDatabase.typeMapping.read(
            i0.DriftSqlType.int,
            data['${effectivePrefix}position'],
          )!,
      emailRef: attachedDatabase.typeMapping.read(
        i0.DriftSqlType.string,
        data['${effectivePrefix}email_ref'],
      ),
      userKeyRef: attachedDatabase.typeMapping.read(
        i0.DriftSqlType.string,
        data['${effectivePrefix}user_key_ref'],
      ),
      person: attachedDatabase.typeMapping.read(
        i0.DriftSqlType.string,
        data['${effectivePrefix}person'],
      ),
    );
  }

  @override
  $SongContributorsTable createAlias(String alias) {
    return $SongContributorsTable(attachedDatabase, alias);
  }

  @override
  bool get withoutRowId => true;
}

class SongContributorRow extends i0.DataClass
    implements i0.Insertable<i1.SongContributorRow> {
  final String songId;
  final int position;

  /// Adres w postaci `normalizedEmail` — ujednolicany przy wstawianiu
  /// (`songRows`). Osoby z rejestru szuka się po nim wprost (`searchSongs`).
  final String? emailRef;
  final String? userKeyRef;

  /// Osoba (`Person.toApiJsonMap`, JSON) tak, jak w mapie piosenki — migawka,
  /// po której nic się nie filtruje. `NULL`, gdy wpis jej nie ma.
  final String? person;
  const SongContributorRow({
    required this.songId,
    required this.position,
    this.emailRef,
    this.userKeyRef,
    this.person,
  });
  @override
  Map<String, i0.Expression> toColumns(bool nullToAbsent) {
    final map = <String, i0.Expression>{};
    map['song_id'] = i0.Variable<String>(songId);
    map['position'] = i0.Variable<int>(position);
    if (!nullToAbsent || emailRef != null) {
      map['email_ref'] = i0.Variable<String>(emailRef);
    }
    if (!nullToAbsent || userKeyRef != null) {
      map['user_key_ref'] = i0.Variable<String>(userKeyRef);
    }
    if (!nullToAbsent || person != null) {
      map['person'] = i0.Variable<String>(person);
    }
    return map;
  }

  i1.SongContributorsCompanion toCompanion(bool nullToAbsent) {
    return i1.SongContributorsCompanion(
      songId: i0.Value(songId),
      position: i0.Value(position),
      emailRef:
          emailRef == null && nullToAbsent
              ? const i0.Value.absent()
              : i0.Value(emailRef),
      userKeyRef:
          userKeyRef == null && nullToAbsent
              ? const i0.Value.absent()
              : i0.Value(userKeyRef),
      person:
          person == null && nullToAbsent
              ? const i0.Value.absent()
              : i0.Value(person),
    );
  }

  factory SongContributorRow.fromJson(
    Map<String, dynamic> json, {
    i0.ValueSerializer? serializer,
  }) {
    serializer ??= i0.driftRuntimeOptions.defaultSerializer;
    return SongContributorRow(
      songId: serializer.fromJson<String>(json['songId']),
      position: serializer.fromJson<int>(json['position']),
      emailRef: serializer.fromJson<String?>(json['emailRef']),
      userKeyRef: serializer.fromJson<String?>(json['userKeyRef']),
      person: serializer.fromJson<String?>(json['person']),
    );
  }
  @override
  Map<String, dynamic> toJson({i0.ValueSerializer? serializer}) {
    serializer ??= i0.driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'songId': serializer.toJson<String>(songId),
      'position': serializer.toJson<int>(position),
      'emailRef': serializer.toJson<String?>(emailRef),
      'userKeyRef': serializer.toJson<String?>(userKeyRef),
      'person': serializer.toJson<String?>(person),
    };
  }

  i1.SongContributorRow copyWith({
    String? songId,
    int? position,
    i0.Value<String?> emailRef = const i0.Value.absent(),
    i0.Value<String?> userKeyRef = const i0.Value.absent(),
    i0.Value<String?> person = const i0.Value.absent(),
  }) => i1.SongContributorRow(
    songId: songId ?? this.songId,
    position: position ?? this.position,
    emailRef: emailRef.present ? emailRef.value : this.emailRef,
    userKeyRef: userKeyRef.present ? userKeyRef.value : this.userKeyRef,
    person: person.present ? person.value : this.person,
  );
  SongContributorRow copyWithCompanion(i1.SongContributorsCompanion data) {
    return SongContributorRow(
      songId: data.songId.present ? data.songId.value : this.songId,
      position: data.position.present ? data.position.value : this.position,
      emailRef: data.emailRef.present ? data.emailRef.value : this.emailRef,
      userKeyRef:
          data.userKeyRef.present ? data.userKeyRef.value : this.userKeyRef,
      person: data.person.present ? data.person.value : this.person,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SongContributorRow(')
          ..write('songId: $songId, ')
          ..write('position: $position, ')
          ..write('emailRef: $emailRef, ')
          ..write('userKeyRef: $userKeyRef, ')
          ..write('person: $person')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(songId, position, emailRef, userKeyRef, person);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is i1.SongContributorRow &&
          other.songId == this.songId &&
          other.position == this.position &&
          other.emailRef == this.emailRef &&
          other.userKeyRef == this.userKeyRef &&
          other.person == this.person);
}

class SongContributorsCompanion
    extends i0.UpdateCompanion<i1.SongContributorRow> {
  final i0.Value<String> songId;
  final i0.Value<int> position;
  final i0.Value<String?> emailRef;
  final i0.Value<String?> userKeyRef;
  final i0.Value<String?> person;
  const SongContributorsCompanion({
    this.songId = const i0.Value.absent(),
    this.position = const i0.Value.absent(),
    this.emailRef = const i0.Value.absent(),
    this.userKeyRef = const i0.Value.absent(),
    this.person = const i0.Value.absent(),
  });
  SongContributorsCompanion.insert({
    required String songId,
    required int position,
    this.emailRef = const i0.Value.absent(),
    this.userKeyRef = const i0.Value.absent(),
    this.person = const i0.Value.absent(),
  }) : songId = i0.Value(songId),
       position = i0.Value(position);
  static i0.Insertable<i1.SongContributorRow> custom({
    i0.Expression<String>? songId,
    i0.Expression<int>? position,
    i0.Expression<String>? emailRef,
    i0.Expression<String>? userKeyRef,
    i0.Expression<String>? person,
  }) {
    return i0.RawValuesInsertable({
      if (songId != null) 'song_id': songId,
      if (position != null) 'position': position,
      if (emailRef != null) 'email_ref': emailRef,
      if (userKeyRef != null) 'user_key_ref': userKeyRef,
      if (person != null) 'person': person,
    });
  }

  i1.SongContributorsCompanion copyWith({
    i0.Value<String>? songId,
    i0.Value<int>? position,
    i0.Value<String?>? emailRef,
    i0.Value<String?>? userKeyRef,
    i0.Value<String?>? person,
  }) {
    return i1.SongContributorsCompanion(
      songId: songId ?? this.songId,
      position: position ?? this.position,
      emailRef: emailRef ?? this.emailRef,
      userKeyRef: userKeyRef ?? this.userKeyRef,
      person: person ?? this.person,
    );
  }

  @override
  Map<String, i0.Expression> toColumns(bool nullToAbsent) {
    final map = <String, i0.Expression>{};
    if (songId.present) {
      map['song_id'] = i0.Variable<String>(songId.value);
    }
    if (position.present) {
      map['position'] = i0.Variable<int>(position.value);
    }
    if (emailRef.present) {
      map['email_ref'] = i0.Variable<String>(emailRef.value);
    }
    if (userKeyRef.present) {
      map['user_key_ref'] = i0.Variable<String>(userKeyRef.value);
    }
    if (person.present) {
      map['person'] = i0.Variable<String>(person.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SongContributorsCompanion(')
          ..write('songId: $songId, ')
          ..write('position: $position, ')
          ..write('emailRef: $emailRef, ')
          ..write('userKeyRef: $userKeyRef, ')
          ..write('person: $person')
          ..write(')'))
        .toString();
  }
}
