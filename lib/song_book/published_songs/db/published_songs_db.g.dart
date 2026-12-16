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
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _performersMeta = const VerificationMeta(
    'performers',
  );
  @override
  late final GeneratedColumn<String> performers = GeneratedColumn<String>(
    'performers',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _tagsMeta = const VerificationMeta('tags');
  @override
  late final GeneratedColumn<String> tags = GeneratedColumn<String>(
    'tags',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _ytVideoIdMeta = const VerificationMeta(
    'ytVideoId',
  );
  @override
  late final GeneratedColumn<String> ytVideoId = GeneratedColumn<String>(
    'yt_video_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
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
  static const VerificationMeta _metaMapMeta = const VerificationMeta(
    'metaMap',
  );
  @override
  late final GeneratedColumn<String> metaMap = GeneratedColumn<String>(
    'meta_map',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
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
  static const VerificationMeta _searchTitlesMeta = const VerificationMeta(
    'searchTitles',
  );
  @override
  late final GeneratedColumn<String> searchTitles = GeneratedColumn<String>(
    'search_titles',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _searchCreatorsMeta = const VerificationMeta(
    'searchCreators',
  );
  @override
  late final GeneratedColumn<String> searchCreators = GeneratedColumn<String>(
    'search_creators',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _searchOriginsMeta = const VerificationMeta(
    'searchOrigins',
  );
  @override
  late final GeneratedColumn<String> searchOrigins = GeneratedColumn<String>(
    'search_origins',
    aliasedName,
    false,
    type: DriftSqlType.string,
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
  static const VerificationMeta _searchContributorsMeta =
      const VerificationMeta('searchContributors');
  @override
  late final GeneratedColumn<String> searchContributors =
      GeneratedColumn<String>(
        'search_contributors',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _contribEmailsMeta = const VerificationMeta(
    'contribEmails',
  );
  @override
  late final GeneratedColumn<String> contribEmails = GeneratedColumn<String>(
    'contrib_emails',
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
    title,
    performers,
    tags,
    ytVideoId,
    hasChords,
    metaMap,
    body,
    searchTitles,
    searchCreators,
    searchOrigins,
    searchText,
    searchContributors,
    contribEmails,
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
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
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
    if (data.containsKey('yt_video_id')) {
      context.handle(
        _ytVideoIdMeta,
        ytVideoId.isAcceptableOrUnknown(data['yt_video_id']!, _ytVideoIdMeta),
      );
    }
    if (data.containsKey('has_chords')) {
      context.handle(
        _hasChordsMeta,
        hasChords.isAcceptableOrUnknown(data['has_chords']!, _hasChordsMeta),
      );
    } else if (isInserting) {
      context.missing(_hasChordsMeta);
    }
    if (data.containsKey('meta_map')) {
      context.handle(
        _metaMapMeta,
        metaMap.isAcceptableOrUnknown(data['meta_map']!, _metaMapMeta),
      );
    } else if (isInserting) {
      context.missing(_metaMapMeta);
    }
    if (data.containsKey('body')) {
      context.handle(
        _bodyMeta,
        body.isAcceptableOrUnknown(data['body']!, _bodyMeta),
      );
    } else if (isInserting) {
      context.missing(_bodyMeta);
    }
    if (data.containsKey('search_titles')) {
      context.handle(
        _searchTitlesMeta,
        searchTitles.isAcceptableOrUnknown(
          data['search_titles']!,
          _searchTitlesMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_searchTitlesMeta);
    }
    if (data.containsKey('search_creators')) {
      context.handle(
        _searchCreatorsMeta,
        searchCreators.isAcceptableOrUnknown(
          data['search_creators']!,
          _searchCreatorsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_searchCreatorsMeta);
    }
    if (data.containsKey('search_origins')) {
      context.handle(
        _searchOriginsMeta,
        searchOrigins.isAcceptableOrUnknown(
          data['search_origins']!,
          _searchOriginsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_searchOriginsMeta);
    }
    if (data.containsKey('search_text')) {
      context.handle(
        _searchTextMeta,
        searchText.isAcceptableOrUnknown(data['search_text']!, _searchTextMeta),
      );
    } else if (isInserting) {
      context.missing(_searchTextMeta);
    }
    if (data.containsKey('search_contributors')) {
      context.handle(
        _searchContributorsMeta,
        searchContributors.isAcceptableOrUnknown(
          data['search_contributors']!,
          _searchContributorsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_searchContributorsMeta);
    }
    if (data.containsKey('contrib_emails')) {
      context.handle(
        _contribEmailsMeta,
        contribEmails.isAcceptableOrUnknown(
          data['contrib_emails']!,
          _contribEmailsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_contribEmailsMeta);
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
      title:
          attachedDatabase.typeMapping.read(
            DriftSqlType.string,
            data['${effectivePrefix}title'],
          )!,
      performers:
          attachedDatabase.typeMapping.read(
            DriftSqlType.string,
            data['${effectivePrefix}performers'],
          )!,
      tags:
          attachedDatabase.typeMapping.read(
            DriftSqlType.string,
            data['${effectivePrefix}tags'],
          )!,
      ytVideoId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}yt_video_id'],
      ),
      hasChords:
          attachedDatabase.typeMapping.read(
            DriftSqlType.bool,
            data['${effectivePrefix}has_chords'],
          )!,
      metaMap:
          attachedDatabase.typeMapping.read(
            DriftSqlType.string,
            data['${effectivePrefix}meta_map'],
          )!,
      body:
          attachedDatabase.typeMapping.read(
            DriftSqlType.blob,
            data['${effectivePrefix}body'],
          )!,
      searchTitles:
          attachedDatabase.typeMapping.read(
            DriftSqlType.string,
            data['${effectivePrefix}search_titles'],
          )!,
      searchCreators:
          attachedDatabase.typeMapping.read(
            DriftSqlType.string,
            data['${effectivePrefix}search_creators'],
          )!,
      searchOrigins:
          attachedDatabase.typeMapping.read(
            DriftSqlType.string,
            data['${effectivePrefix}search_origins'],
          )!,
      searchText:
          attachedDatabase.typeMapping.read(
            DriftSqlType.string,
            data['${effectivePrefix}search_text'],
          )!,
      searchContributors:
          attachedDatabase.typeMapping.read(
            DriftSqlType.string,
            data['${effectivePrefix}search_contributors'],
          )!,
      contribEmails:
          attachedDatabase.typeMapping.read(
            DriftSqlType.string,
            data['${effectivePrefix}contrib_emails'],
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
  final String title;

  /// Lista napisów (JSON).
  final String performers;

  /// Lista napisów (JSON).
  final String tags;
  final String? ytVideoId;
  final bool hasChords;

  /// Mapa piosenki bez części i refrenu (JSON) — z nią i [body] cała mapa.
  final String metaMap;

  /// Części i refren piosenki, spakowany JSON (`encodeSongBody`). Z [metaMap]
  /// daje całą mapę piosenki (`songMapOf`).
  final Uint8List body;

  /// Tytuł i tytuły ukryte, każdy poprzedzony `\n`.
  final String searchTitles;

  /// Autorzy, kompozytorzy, wykonawcy — rozdzielone `\n`.
  final String searchCreators;

  /// Nazwy z pochodzenia — rozdzielone `\n`.
  final String searchOrigins;

  /// Słowa piosenki.
  final String searchText;

  /// Imiona osób dodających zapisane w piosence — rozdzielone `\n`.
  final String searchContributors;

  /// Adresy osób dodających, każdy między `\n` (puste, gdy brak). Osoby
  /// z rejestru szuka się po adresach — imion z rejestru w bazie nie ma.
  final String contribEmails;
  const SongRow({
    required this.id,
    required this.pool,
    required this.position,
    required this.title,
    required this.performers,
    required this.tags,
    this.ytVideoId,
    required this.hasChords,
    required this.metaMap,
    required this.body,
    required this.searchTitles,
    required this.searchCreators,
    required this.searchOrigins,
    required this.searchText,
    required this.searchContributors,
    required this.contribEmails,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    {
      map['pool'] = Variable<String>($SongsTable.$converterpool.toSql(pool));
    }
    map['position'] = Variable<int>(position);
    map['title'] = Variable<String>(title);
    map['performers'] = Variable<String>(performers);
    map['tags'] = Variable<String>(tags);
    if (!nullToAbsent || ytVideoId != null) {
      map['yt_video_id'] = Variable<String>(ytVideoId);
    }
    map['has_chords'] = Variable<bool>(hasChords);
    map['meta_map'] = Variable<String>(metaMap);
    map['body'] = Variable<Uint8List>(body);
    map['search_titles'] = Variable<String>(searchTitles);
    map['search_creators'] = Variable<String>(searchCreators);
    map['search_origins'] = Variable<String>(searchOrigins);
    map['search_text'] = Variable<String>(searchText);
    map['search_contributors'] = Variable<String>(searchContributors);
    map['contrib_emails'] = Variable<String>(contribEmails);
    return map;
  }

  SongsCompanion toCompanion(bool nullToAbsent) {
    return SongsCompanion(
      id: Value(id),
      pool: Value(pool),
      position: Value(position),
      title: Value(title),
      performers: Value(performers),
      tags: Value(tags),
      ytVideoId:
          ytVideoId == null && nullToAbsent
              ? const Value.absent()
              : Value(ytVideoId),
      hasChords: Value(hasChords),
      metaMap: Value(metaMap),
      body: Value(body),
      searchTitles: Value(searchTitles),
      searchCreators: Value(searchCreators),
      searchOrigins: Value(searchOrigins),
      searchText: Value(searchText),
      searchContributors: Value(searchContributors),
      contribEmails: Value(contribEmails),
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
      title: serializer.fromJson<String>(json['title']),
      performers: serializer.fromJson<String>(json['performers']),
      tags: serializer.fromJson<String>(json['tags']),
      ytVideoId: serializer.fromJson<String?>(json['ytVideoId']),
      hasChords: serializer.fromJson<bool>(json['hasChords']),
      metaMap: serializer.fromJson<String>(json['metaMap']),
      body: serializer.fromJson<Uint8List>(json['body']),
      searchTitles: serializer.fromJson<String>(json['searchTitles']),
      searchCreators: serializer.fromJson<String>(json['searchCreators']),
      searchOrigins: serializer.fromJson<String>(json['searchOrigins']),
      searchText: serializer.fromJson<String>(json['searchText']),
      searchContributors: serializer.fromJson<String>(
        json['searchContributors'],
      ),
      contribEmails: serializer.fromJson<String>(json['contribEmails']),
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
      'title': serializer.toJson<String>(title),
      'performers': serializer.toJson<String>(performers),
      'tags': serializer.toJson<String>(tags),
      'ytVideoId': serializer.toJson<String?>(ytVideoId),
      'hasChords': serializer.toJson<bool>(hasChords),
      'metaMap': serializer.toJson<String>(metaMap),
      'body': serializer.toJson<Uint8List>(body),
      'searchTitles': serializer.toJson<String>(searchTitles),
      'searchCreators': serializer.toJson<String>(searchCreators),
      'searchOrigins': serializer.toJson<String>(searchOrigins),
      'searchText': serializer.toJson<String>(searchText),
      'searchContributors': serializer.toJson<String>(searchContributors),
      'contribEmails': serializer.toJson<String>(contribEmails),
    };
  }

  SongRow copyWith({
    String? id,
    SongPool? pool,
    int? position,
    String? title,
    String? performers,
    String? tags,
    Value<String?> ytVideoId = const Value.absent(),
    bool? hasChords,
    String? metaMap,
    Uint8List? body,
    String? searchTitles,
    String? searchCreators,
    String? searchOrigins,
    String? searchText,
    String? searchContributors,
    String? contribEmails,
  }) => SongRow(
    id: id ?? this.id,
    pool: pool ?? this.pool,
    position: position ?? this.position,
    title: title ?? this.title,
    performers: performers ?? this.performers,
    tags: tags ?? this.tags,
    ytVideoId: ytVideoId.present ? ytVideoId.value : this.ytVideoId,
    hasChords: hasChords ?? this.hasChords,
    metaMap: metaMap ?? this.metaMap,
    body: body ?? this.body,
    searchTitles: searchTitles ?? this.searchTitles,
    searchCreators: searchCreators ?? this.searchCreators,
    searchOrigins: searchOrigins ?? this.searchOrigins,
    searchText: searchText ?? this.searchText,
    searchContributors: searchContributors ?? this.searchContributors,
    contribEmails: contribEmails ?? this.contribEmails,
  );
  SongRow copyWithCompanion(SongsCompanion data) {
    return SongRow(
      id: data.id.present ? data.id.value : this.id,
      pool: data.pool.present ? data.pool.value : this.pool,
      position: data.position.present ? data.position.value : this.position,
      title: data.title.present ? data.title.value : this.title,
      performers:
          data.performers.present ? data.performers.value : this.performers,
      tags: data.tags.present ? data.tags.value : this.tags,
      ytVideoId: data.ytVideoId.present ? data.ytVideoId.value : this.ytVideoId,
      hasChords: data.hasChords.present ? data.hasChords.value : this.hasChords,
      metaMap: data.metaMap.present ? data.metaMap.value : this.metaMap,
      body: data.body.present ? data.body.value : this.body,
      searchTitles:
          data.searchTitles.present
              ? data.searchTitles.value
              : this.searchTitles,
      searchCreators:
          data.searchCreators.present
              ? data.searchCreators.value
              : this.searchCreators,
      searchOrigins:
          data.searchOrigins.present
              ? data.searchOrigins.value
              : this.searchOrigins,
      searchText:
          data.searchText.present ? data.searchText.value : this.searchText,
      searchContributors:
          data.searchContributors.present
              ? data.searchContributors.value
              : this.searchContributors,
      contribEmails:
          data.contribEmails.present
              ? data.contribEmails.value
              : this.contribEmails,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SongRow(')
          ..write('id: $id, ')
          ..write('pool: $pool, ')
          ..write('position: $position, ')
          ..write('title: $title, ')
          ..write('performers: $performers, ')
          ..write('tags: $tags, ')
          ..write('ytVideoId: $ytVideoId, ')
          ..write('hasChords: $hasChords, ')
          ..write('metaMap: $metaMap, ')
          ..write('body: $body, ')
          ..write('searchTitles: $searchTitles, ')
          ..write('searchCreators: $searchCreators, ')
          ..write('searchOrigins: $searchOrigins, ')
          ..write('searchText: $searchText, ')
          ..write('searchContributors: $searchContributors, ')
          ..write('contribEmails: $contribEmails')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    pool,
    position,
    title,
    performers,
    tags,
    ytVideoId,
    hasChords,
    metaMap,
    $driftBlobEquality.hash(body),
    searchTitles,
    searchCreators,
    searchOrigins,
    searchText,
    searchContributors,
    contribEmails,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SongRow &&
          other.id == this.id &&
          other.pool == this.pool &&
          other.position == this.position &&
          other.title == this.title &&
          other.performers == this.performers &&
          other.tags == this.tags &&
          other.ytVideoId == this.ytVideoId &&
          other.hasChords == this.hasChords &&
          other.metaMap == this.metaMap &&
          $driftBlobEquality.equals(other.body, this.body) &&
          other.searchTitles == this.searchTitles &&
          other.searchCreators == this.searchCreators &&
          other.searchOrigins == this.searchOrigins &&
          other.searchText == this.searchText &&
          other.searchContributors == this.searchContributors &&
          other.contribEmails == this.contribEmails);
}

class SongsCompanion extends UpdateCompanion<SongRow> {
  final Value<String> id;
  final Value<SongPool> pool;
  final Value<int> position;
  final Value<String> title;
  final Value<String> performers;
  final Value<String> tags;
  final Value<String?> ytVideoId;
  final Value<bool> hasChords;
  final Value<String> metaMap;
  final Value<Uint8List> body;
  final Value<String> searchTitles;
  final Value<String> searchCreators;
  final Value<String> searchOrigins;
  final Value<String> searchText;
  final Value<String> searchContributors;
  final Value<String> contribEmails;
  final Value<int> rowid;
  const SongsCompanion({
    this.id = const Value.absent(),
    this.pool = const Value.absent(),
    this.position = const Value.absent(),
    this.title = const Value.absent(),
    this.performers = const Value.absent(),
    this.tags = const Value.absent(),
    this.ytVideoId = const Value.absent(),
    this.hasChords = const Value.absent(),
    this.metaMap = const Value.absent(),
    this.body = const Value.absent(),
    this.searchTitles = const Value.absent(),
    this.searchCreators = const Value.absent(),
    this.searchOrigins = const Value.absent(),
    this.searchText = const Value.absent(),
    this.searchContributors = const Value.absent(),
    this.contribEmails = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SongsCompanion.insert({
    required String id,
    required SongPool pool,
    required int position,
    required String title,
    required String performers,
    required String tags,
    this.ytVideoId = const Value.absent(),
    required bool hasChords,
    required String metaMap,
    required Uint8List body,
    required String searchTitles,
    required String searchCreators,
    required String searchOrigins,
    required String searchText,
    required String searchContributors,
    required String contribEmails,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       pool = Value(pool),
       position = Value(position),
       title = Value(title),
       performers = Value(performers),
       tags = Value(tags),
       hasChords = Value(hasChords),
       metaMap = Value(metaMap),
       body = Value(body),
       searchTitles = Value(searchTitles),
       searchCreators = Value(searchCreators),
       searchOrigins = Value(searchOrigins),
       searchText = Value(searchText),
       searchContributors = Value(searchContributors),
       contribEmails = Value(contribEmails);
  static Insertable<SongRow> custom({
    Expression<String>? id,
    Expression<String>? pool,
    Expression<int>? position,
    Expression<String>? title,
    Expression<String>? performers,
    Expression<String>? tags,
    Expression<String>? ytVideoId,
    Expression<bool>? hasChords,
    Expression<String>? metaMap,
    Expression<Uint8List>? body,
    Expression<String>? searchTitles,
    Expression<String>? searchCreators,
    Expression<String>? searchOrigins,
    Expression<String>? searchText,
    Expression<String>? searchContributors,
    Expression<String>? contribEmails,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (pool != null) 'pool': pool,
      if (position != null) 'position': position,
      if (title != null) 'title': title,
      if (performers != null) 'performers': performers,
      if (tags != null) 'tags': tags,
      if (ytVideoId != null) 'yt_video_id': ytVideoId,
      if (hasChords != null) 'has_chords': hasChords,
      if (metaMap != null) 'meta_map': metaMap,
      if (body != null) 'body': body,
      if (searchTitles != null) 'search_titles': searchTitles,
      if (searchCreators != null) 'search_creators': searchCreators,
      if (searchOrigins != null) 'search_origins': searchOrigins,
      if (searchText != null) 'search_text': searchText,
      if (searchContributors != null) 'search_contributors': searchContributors,
      if (contribEmails != null) 'contrib_emails': contribEmails,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SongsCompanion copyWith({
    Value<String>? id,
    Value<SongPool>? pool,
    Value<int>? position,
    Value<String>? title,
    Value<String>? performers,
    Value<String>? tags,
    Value<String?>? ytVideoId,
    Value<bool>? hasChords,
    Value<String>? metaMap,
    Value<Uint8List>? body,
    Value<String>? searchTitles,
    Value<String>? searchCreators,
    Value<String>? searchOrigins,
    Value<String>? searchText,
    Value<String>? searchContributors,
    Value<String>? contribEmails,
    Value<int>? rowid,
  }) {
    return SongsCompanion(
      id: id ?? this.id,
      pool: pool ?? this.pool,
      position: position ?? this.position,
      title: title ?? this.title,
      performers: performers ?? this.performers,
      tags: tags ?? this.tags,
      ytVideoId: ytVideoId ?? this.ytVideoId,
      hasChords: hasChords ?? this.hasChords,
      metaMap: metaMap ?? this.metaMap,
      body: body ?? this.body,
      searchTitles: searchTitles ?? this.searchTitles,
      searchCreators: searchCreators ?? this.searchCreators,
      searchOrigins: searchOrigins ?? this.searchOrigins,
      searchText: searchText ?? this.searchText,
      searchContributors: searchContributors ?? this.searchContributors,
      contribEmails: contribEmails ?? this.contribEmails,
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
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (performers.present) {
      map['performers'] = Variable<String>(performers.value);
    }
    if (tags.present) {
      map['tags'] = Variable<String>(tags.value);
    }
    if (ytVideoId.present) {
      map['yt_video_id'] = Variable<String>(ytVideoId.value);
    }
    if (hasChords.present) {
      map['has_chords'] = Variable<bool>(hasChords.value);
    }
    if (metaMap.present) {
      map['meta_map'] = Variable<String>(metaMap.value);
    }
    if (body.present) {
      map['body'] = Variable<Uint8List>(body.value);
    }
    if (searchTitles.present) {
      map['search_titles'] = Variable<String>(searchTitles.value);
    }
    if (searchCreators.present) {
      map['search_creators'] = Variable<String>(searchCreators.value);
    }
    if (searchOrigins.present) {
      map['search_origins'] = Variable<String>(searchOrigins.value);
    }
    if (searchText.present) {
      map['search_text'] = Variable<String>(searchText.value);
    }
    if (searchContributors.present) {
      map['search_contributors'] = Variable<String>(searchContributors.value);
    }
    if (contribEmails.present) {
      map['contrib_emails'] = Variable<String>(contribEmails.value);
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
          ..write('title: $title, ')
          ..write('performers: $performers, ')
          ..write('tags: $tags, ')
          ..write('ytVideoId: $ytVideoId, ')
          ..write('hasChords: $hasChords, ')
          ..write('metaMap: $metaMap, ')
          ..write('body: $body, ')
          ..write('searchTitles: $searchTitles, ')
          ..write('searchCreators: $searchCreators, ')
          ..write('searchOrigins: $searchOrigins, ')
          ..write('searchText: $searchText, ')
          ..write('searchContributors: $searchContributors, ')
          ..write('contribEmails: $contribEmails, ')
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
      required String title,
      required String performers,
      required String tags,
      Value<String?> ytVideoId,
      required bool hasChords,
      required String metaMap,
      required Uint8List body,
      required String searchTitles,
      required String searchCreators,
      required String searchOrigins,
      required String searchText,
      required String searchContributors,
      required String contribEmails,
      Value<int> rowid,
    });
typedef $$SongsTableUpdateCompanionBuilder =
    SongsCompanion Function({
      Value<String> id,
      Value<SongPool> pool,
      Value<int> position,
      Value<String> title,
      Value<String> performers,
      Value<String> tags,
      Value<String?> ytVideoId,
      Value<bool> hasChords,
      Value<String> metaMap,
      Value<Uint8List> body,
      Value<String> searchTitles,
      Value<String> searchCreators,
      Value<String> searchOrigins,
      Value<String> searchText,
      Value<String> searchContributors,
      Value<String> contribEmails,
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

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get performers => $composableBuilder(
    column: $table.performers,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get tags => $composableBuilder(
    column: $table.tags,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get ytVideoId => $composableBuilder(
    column: $table.ytVideoId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get hasChords => $composableBuilder(
    column: $table.hasChords,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get metaMap => $composableBuilder(
    column: $table.metaMap,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<Uint8List> get body => $composableBuilder(
    column: $table.body,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get searchTitles => $composableBuilder(
    column: $table.searchTitles,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get searchCreators => $composableBuilder(
    column: $table.searchCreators,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get searchOrigins => $composableBuilder(
    column: $table.searchOrigins,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get searchText => $composableBuilder(
    column: $table.searchText,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get searchContributors => $composableBuilder(
    column: $table.searchContributors,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get contribEmails => $composableBuilder(
    column: $table.contribEmails,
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

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get performers => $composableBuilder(
    column: $table.performers,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tags => $composableBuilder(
    column: $table.tags,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get ytVideoId => $composableBuilder(
    column: $table.ytVideoId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get hasChords => $composableBuilder(
    column: $table.hasChords,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get metaMap => $composableBuilder(
    column: $table.metaMap,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<Uint8List> get body => $composableBuilder(
    column: $table.body,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get searchTitles => $composableBuilder(
    column: $table.searchTitles,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get searchCreators => $composableBuilder(
    column: $table.searchCreators,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get searchOrigins => $composableBuilder(
    column: $table.searchOrigins,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get searchText => $composableBuilder(
    column: $table.searchText,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get searchContributors => $composableBuilder(
    column: $table.searchContributors,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get contribEmails => $composableBuilder(
    column: $table.contribEmails,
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

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get performers => $composableBuilder(
    column: $table.performers,
    builder: (column) => column,
  );

  GeneratedColumn<String> get tags =>
      $composableBuilder(column: $table.tags, builder: (column) => column);

  GeneratedColumn<String> get ytVideoId =>
      $composableBuilder(column: $table.ytVideoId, builder: (column) => column);

  GeneratedColumn<bool> get hasChords =>
      $composableBuilder(column: $table.hasChords, builder: (column) => column);

  GeneratedColumn<String> get metaMap =>
      $composableBuilder(column: $table.metaMap, builder: (column) => column);

  GeneratedColumn<Uint8List> get body =>
      $composableBuilder(column: $table.body, builder: (column) => column);

  GeneratedColumn<String> get searchTitles => $composableBuilder(
    column: $table.searchTitles,
    builder: (column) => column,
  );

  GeneratedColumn<String> get searchCreators => $composableBuilder(
    column: $table.searchCreators,
    builder: (column) => column,
  );

  GeneratedColumn<String> get searchOrigins => $composableBuilder(
    column: $table.searchOrigins,
    builder: (column) => column,
  );

  GeneratedColumn<String> get searchText => $composableBuilder(
    column: $table.searchText,
    builder: (column) => column,
  );

  GeneratedColumn<String> get searchContributors => $composableBuilder(
    column: $table.searchContributors,
    builder: (column) => column,
  );

  GeneratedColumn<String> get contribEmails => $composableBuilder(
    column: $table.contribEmails,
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
                Value<String> title = const Value.absent(),
                Value<String> performers = const Value.absent(),
                Value<String> tags = const Value.absent(),
                Value<String?> ytVideoId = const Value.absent(),
                Value<bool> hasChords = const Value.absent(),
                Value<String> metaMap = const Value.absent(),
                Value<Uint8List> body = const Value.absent(),
                Value<String> searchTitles = const Value.absent(),
                Value<String> searchCreators = const Value.absent(),
                Value<String> searchOrigins = const Value.absent(),
                Value<String> searchText = const Value.absent(),
                Value<String> searchContributors = const Value.absent(),
                Value<String> contribEmails = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SongsCompanion(
                id: id,
                pool: pool,
                position: position,
                title: title,
                performers: performers,
                tags: tags,
                ytVideoId: ytVideoId,
                hasChords: hasChords,
                metaMap: metaMap,
                body: body,
                searchTitles: searchTitles,
                searchCreators: searchCreators,
                searchOrigins: searchOrigins,
                searchText: searchText,
                searchContributors: searchContributors,
                contribEmails: contribEmails,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required SongPool pool,
                required int position,
                required String title,
                required String performers,
                required String tags,
                Value<String?> ytVideoId = const Value.absent(),
                required bool hasChords,
                required String metaMap,
                required Uint8List body,
                required String searchTitles,
                required String searchCreators,
                required String searchOrigins,
                required String searchText,
                required String searchContributors,
                required String contribEmails,
                Value<int> rowid = const Value.absent(),
              }) => SongsCompanion.insert(
                id: id,
                pool: pool,
                position: position,
                title: title,
                performers: performers,
                tags: tags,
                ytVideoId: ytVideoId,
                hasChords: hasChords,
                metaMap: metaMap,
                body: body,
                searchTitles: searchTitles,
                searchCreators: searchCreators,
                searchOrigins: searchOrigins,
                searchText: searchText,
                searchContributors: searchContributors,
                contribEmails: contribEmails,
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
