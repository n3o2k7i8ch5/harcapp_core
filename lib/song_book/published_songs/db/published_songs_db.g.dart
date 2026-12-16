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
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _hidTitlesMeta = const VerificationMeta(
    'hidTitles',
  );
  @override
  late final GeneratedColumn<String> hidTitles = GeneratedColumn<String>(
    'hid_titles',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _authorsMeta = const VerificationMeta(
    'authors',
  );
  @override
  late final GeneratedColumn<String> authors = GeneratedColumn<String>(
    'authors',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _composersMeta = const VerificationMeta(
    'composers',
  );
  @override
  late final GeneratedColumn<String> composers = GeneratedColumn<String>(
    'composers',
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
  static const VerificationMeta _originsMeta = const VerificationMeta(
    'origins',
  );
  @override
  late final GeneratedColumn<String> origins = GeneratedColumn<String>(
    'origins',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _releaseDateMeta = const VerificationMeta(
    'releaseDate',
  );
  @override
  late final GeneratedColumn<String> releaseDate = GeneratedColumn<String>(
    'release_date',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _showRelDateMonthMeta = const VerificationMeta(
    'showRelDateMonth',
  );
  @override
  late final GeneratedColumn<bool> showRelDateMonth = GeneratedColumn<bool>(
    'show_rel_date_month',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("show_rel_date_month" IN (0, 1))',
    ),
  );
  static const VerificationMeta _showRelDateDayMeta = const VerificationMeta(
    'showRelDateDay',
  );
  @override
  late final GeneratedColumn<bool> showRelDateDay = GeneratedColumn<bool>(
    'show_rel_date_day',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("show_rel_date_day" IN (0, 1))',
    ),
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
  static const VerificationMeta _contributorEmailMeta = const VerificationMeta(
    'contributorEmail',
  );
  @override
  late final GeneratedColumn<String> contributorEmail = GeneratedColumn<String>(
    'contributor_email',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _contributionDateMeta = const VerificationMeta(
    'contributionDate',
  );
  @override
  late final GeneratedColumn<String> contributionDate = GeneratedColumn<String>(
    'contribution_date',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _contributionRulesVersionMeta =
      const VerificationMeta('contributionRulesVersion');
  @override
  late final GeneratedColumn<String> contributionRulesVersion =
      GeneratedColumn<String>(
        'contribution_rules_version',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  @override
  List<GeneratedColumn> get $columns => [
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
      title:
          attachedDatabase.typeMapping.read(
            DriftSqlType.string,
            data['${effectivePrefix}title'],
          )!,
      hidTitles:
          attachedDatabase.typeMapping.read(
            DriftSqlType.string,
            data['${effectivePrefix}hid_titles'],
          )!,
      authors:
          attachedDatabase.typeMapping.read(
            DriftSqlType.string,
            data['${effectivePrefix}authors'],
          )!,
      composers:
          attachedDatabase.typeMapping.read(
            DriftSqlType.string,
            data['${effectivePrefix}composers'],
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
      origins:
          attachedDatabase.typeMapping.read(
            DriftSqlType.string,
            data['${effectivePrefix}origins'],
          )!,
      releaseDate: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}release_date'],
      ),
      showRelDateMonth:
          attachedDatabase.typeMapping.read(
            DriftSqlType.bool,
            data['${effectivePrefix}show_rel_date_month'],
          )!,
      showRelDateDay:
          attachedDatabase.typeMapping.read(
            DriftSqlType.bool,
            data['${effectivePrefix}show_rel_date_day'],
          )!,
      ytVideoId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}yt_video_id'],
      ),
      contributorEmail: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}contributor_email'],
      ),
      contributionDate: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}contribution_date'],
      ),
      contributionRulesVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}contribution_rules_version'],
      ),
    );
  }

  @override
  $SongsTable createAlias(String alias) {
    return $SongsTable(attachedDatabase, alias);
  }
}

class SongRow extends DataClass implements Insertable<SongRow> {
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
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['title'] = Variable<String>(title);
    map['hid_titles'] = Variable<String>(hidTitles);
    map['authors'] = Variable<String>(authors);
    map['composers'] = Variable<String>(composers);
    map['performers'] = Variable<String>(performers);
    map['tags'] = Variable<String>(tags);
    map['origins'] = Variable<String>(origins);
    if (!nullToAbsent || releaseDate != null) {
      map['release_date'] = Variable<String>(releaseDate);
    }
    map['show_rel_date_month'] = Variable<bool>(showRelDateMonth);
    map['show_rel_date_day'] = Variable<bool>(showRelDateDay);
    if (!nullToAbsent || ytVideoId != null) {
      map['yt_video_id'] = Variable<String>(ytVideoId);
    }
    if (!nullToAbsent || contributorEmail != null) {
      map['contributor_email'] = Variable<String>(contributorEmail);
    }
    if (!nullToAbsent || contributionDate != null) {
      map['contribution_date'] = Variable<String>(contributionDate);
    }
    if (!nullToAbsent || contributionRulesVersion != null) {
      map['contribution_rules_version'] = Variable<String>(
        contributionRulesVersion,
      );
    }
    return map;
  }

  SongsCompanion toCompanion(bool nullToAbsent) {
    return SongsCompanion(
      id: Value(id),
      title: Value(title),
      hidTitles: Value(hidTitles),
      authors: Value(authors),
      composers: Value(composers),
      performers: Value(performers),
      tags: Value(tags),
      origins: Value(origins),
      releaseDate:
          releaseDate == null && nullToAbsent
              ? const Value.absent()
              : Value(releaseDate),
      showRelDateMonth: Value(showRelDateMonth),
      showRelDateDay: Value(showRelDateDay),
      ytVideoId:
          ytVideoId == null && nullToAbsent
              ? const Value.absent()
              : Value(ytVideoId),
      contributorEmail:
          contributorEmail == null && nullToAbsent
              ? const Value.absent()
              : Value(contributorEmail),
      contributionDate:
          contributionDate == null && nullToAbsent
              ? const Value.absent()
              : Value(contributionDate),
      contributionRulesVersion:
          contributionRulesVersion == null && nullToAbsent
              ? const Value.absent()
              : Value(contributionRulesVersion),
    );
  }

  factory SongRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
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
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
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

  SongRow copyWith({
    String? id,
    String? title,
    String? hidTitles,
    String? authors,
    String? composers,
    String? performers,
    String? tags,
    String? origins,
    Value<String?> releaseDate = const Value.absent(),
    bool? showRelDateMonth,
    bool? showRelDateDay,
    Value<String?> ytVideoId = const Value.absent(),
    Value<String?> contributorEmail = const Value.absent(),
    Value<String?> contributionDate = const Value.absent(),
    Value<String?> contributionRulesVersion = const Value.absent(),
  }) => SongRow(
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
  SongRow copyWithCompanion(SongsCompanion data) {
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
      (other is SongRow &&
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

class SongsCompanion extends UpdateCompanion<SongRow> {
  final Value<String> id;
  final Value<String> title;
  final Value<String> hidTitles;
  final Value<String> authors;
  final Value<String> composers;
  final Value<String> performers;
  final Value<String> tags;
  final Value<String> origins;
  final Value<String?> releaseDate;
  final Value<bool> showRelDateMonth;
  final Value<bool> showRelDateDay;
  final Value<String?> ytVideoId;
  final Value<String?> contributorEmail;
  final Value<String?> contributionDate;
  final Value<String?> contributionRulesVersion;
  final Value<int> rowid;
  const SongsCompanion({
    this.id = const Value.absent(),
    this.title = const Value.absent(),
    this.hidTitles = const Value.absent(),
    this.authors = const Value.absent(),
    this.composers = const Value.absent(),
    this.performers = const Value.absent(),
    this.tags = const Value.absent(),
    this.origins = const Value.absent(),
    this.releaseDate = const Value.absent(),
    this.showRelDateMonth = const Value.absent(),
    this.showRelDateDay = const Value.absent(),
    this.ytVideoId = const Value.absent(),
    this.contributorEmail = const Value.absent(),
    this.contributionDate = const Value.absent(),
    this.contributionRulesVersion = const Value.absent(),
    this.rowid = const Value.absent(),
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
    this.releaseDate = const Value.absent(),
    required bool showRelDateMonth,
    required bool showRelDateDay,
    this.ytVideoId = const Value.absent(),
    this.contributorEmail = const Value.absent(),
    this.contributionDate = const Value.absent(),
    this.contributionRulesVersion = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       title = Value(title),
       hidTitles = Value(hidTitles),
       authors = Value(authors),
       composers = Value(composers),
       performers = Value(performers),
       tags = Value(tags),
       origins = Value(origins),
       showRelDateMonth = Value(showRelDateMonth),
       showRelDateDay = Value(showRelDateDay);
  static Insertable<SongRow> custom({
    Expression<String>? id,
    Expression<String>? title,
    Expression<String>? hidTitles,
    Expression<String>? authors,
    Expression<String>? composers,
    Expression<String>? performers,
    Expression<String>? tags,
    Expression<String>? origins,
    Expression<String>? releaseDate,
    Expression<bool>? showRelDateMonth,
    Expression<bool>? showRelDateDay,
    Expression<String>? ytVideoId,
    Expression<String>? contributorEmail,
    Expression<String>? contributionDate,
    Expression<String>? contributionRulesVersion,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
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

  SongsCompanion copyWith({
    Value<String>? id,
    Value<String>? title,
    Value<String>? hidTitles,
    Value<String>? authors,
    Value<String>? composers,
    Value<String>? performers,
    Value<String>? tags,
    Value<String>? origins,
    Value<String?>? releaseDate,
    Value<bool>? showRelDateMonth,
    Value<bool>? showRelDateDay,
    Value<String?>? ytVideoId,
    Value<String?>? contributorEmail,
    Value<String?>? contributionDate,
    Value<String?>? contributionRulesVersion,
    Value<int>? rowid,
  }) {
    return SongsCompanion(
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
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (hidTitles.present) {
      map['hid_titles'] = Variable<String>(hidTitles.value);
    }
    if (authors.present) {
      map['authors'] = Variable<String>(authors.value);
    }
    if (composers.present) {
      map['composers'] = Variable<String>(composers.value);
    }
    if (performers.present) {
      map['performers'] = Variable<String>(performers.value);
    }
    if (tags.present) {
      map['tags'] = Variable<String>(tags.value);
    }
    if (origins.present) {
      map['origins'] = Variable<String>(origins.value);
    }
    if (releaseDate.present) {
      map['release_date'] = Variable<String>(releaseDate.value);
    }
    if (showRelDateMonth.present) {
      map['show_rel_date_month'] = Variable<bool>(showRelDateMonth.value);
    }
    if (showRelDateDay.present) {
      map['show_rel_date_day'] = Variable<bool>(showRelDateDay.value);
    }
    if (ytVideoId.present) {
      map['yt_video_id'] = Variable<String>(ytVideoId.value);
    }
    if (contributorEmail.present) {
      map['contributor_email'] = Variable<String>(contributorEmail.value);
    }
    if (contributionDate.present) {
      map['contribution_date'] = Variable<String>(contributionDate.value);
    }
    if (contributionRulesVersion.present) {
      map['contribution_rules_version'] = Variable<String>(
        contributionRulesVersion.value,
      );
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

class $SongIndexTable extends SongIndex
    with TableInfo<$SongIndexTable, SongIndexRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SongIndexTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _songIdMeta = const VerificationMeta('songId');
  @override
  late final GeneratedColumn<String> songId = GeneratedColumn<String>(
    'song_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES songs (id) ON DELETE CASCADE',
    ),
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
    songId,
    position,
    hasChords,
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
  static const String $name = 'song_index';
  @override
  VerificationContext validateIntegrity(
    Insertable<SongIndexRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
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
  Set<GeneratedColumn> get $primaryKey => {songId};
  @override
  SongIndexRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SongIndexRow(
      songId:
          attachedDatabase.typeMapping.read(
            DriftSqlType.string,
            data['${effectivePrefix}song_id'],
          )!,
      position:
          attachedDatabase.typeMapping.read(
            DriftSqlType.int,
            data['${effectivePrefix}position'],
          )!,
      hasChords:
          attachedDatabase.typeMapping.read(
            DriftSqlType.bool,
            data['${effectivePrefix}has_chords'],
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
  $SongIndexTable createAlias(String alias) {
    return $SongIndexTable(attachedDatabase, alias);
  }
}

class SongIndexRow extends DataClass implements Insertable<SongIndexRow> {
  final String songId;

  /// Miejsce w puli — kolejność śpiewnika (z tytułów).
  final int position;

  /// `SongText.hasChords` — liczone w Dart, ta sama reguła w apce i w bazie.
  final bool hasChords;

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
  const SongIndexRow({
    required this.songId,
    required this.position,
    required this.hasChords,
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
    map['song_id'] = Variable<String>(songId);
    map['position'] = Variable<int>(position);
    map['has_chords'] = Variable<bool>(hasChords);
    map['search_titles'] = Variable<String>(searchTitles);
    map['search_creators'] = Variable<String>(searchCreators);
    map['search_origins'] = Variable<String>(searchOrigins);
    map['search_text'] = Variable<String>(searchText);
    map['search_contributors'] = Variable<String>(searchContributors);
    map['contrib_emails'] = Variable<String>(contribEmails);
    return map;
  }

  SongIndexCompanion toCompanion(bool nullToAbsent) {
    return SongIndexCompanion(
      songId: Value(songId),
      position: Value(position),
      hasChords: Value(hasChords),
      searchTitles: Value(searchTitles),
      searchCreators: Value(searchCreators),
      searchOrigins: Value(searchOrigins),
      searchText: Value(searchText),
      searchContributors: Value(searchContributors),
      contribEmails: Value(contribEmails),
    );
  }

  factory SongIndexRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SongIndexRow(
      songId: serializer.fromJson<String>(json['songId']),
      position: serializer.fromJson<int>(json['position']),
      hasChords: serializer.fromJson<bool>(json['hasChords']),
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
      'songId': serializer.toJson<String>(songId),
      'position': serializer.toJson<int>(position),
      'hasChords': serializer.toJson<bool>(hasChords),
      'searchTitles': serializer.toJson<String>(searchTitles),
      'searchCreators': serializer.toJson<String>(searchCreators),
      'searchOrigins': serializer.toJson<String>(searchOrigins),
      'searchText': serializer.toJson<String>(searchText),
      'searchContributors': serializer.toJson<String>(searchContributors),
      'contribEmails': serializer.toJson<String>(contribEmails),
    };
  }

  SongIndexRow copyWith({
    String? songId,
    int? position,
    bool? hasChords,
    String? searchTitles,
    String? searchCreators,
    String? searchOrigins,
    String? searchText,
    String? searchContributors,
    String? contribEmails,
  }) => SongIndexRow(
    songId: songId ?? this.songId,
    position: position ?? this.position,
    hasChords: hasChords ?? this.hasChords,
    searchTitles: searchTitles ?? this.searchTitles,
    searchCreators: searchCreators ?? this.searchCreators,
    searchOrigins: searchOrigins ?? this.searchOrigins,
    searchText: searchText ?? this.searchText,
    searchContributors: searchContributors ?? this.searchContributors,
    contribEmails: contribEmails ?? this.contribEmails,
  );
  SongIndexRow copyWithCompanion(SongIndexCompanion data) {
    return SongIndexRow(
      songId: data.songId.present ? data.songId.value : this.songId,
      position: data.position.present ? data.position.value : this.position,
      hasChords: data.hasChords.present ? data.hasChords.value : this.hasChords,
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
    return (StringBuffer('SongIndexRow(')
          ..write('songId: $songId, ')
          ..write('position: $position, ')
          ..write('hasChords: $hasChords, ')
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
    songId,
    position,
    hasChords,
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
      (other is SongIndexRow &&
          other.songId == this.songId &&
          other.position == this.position &&
          other.hasChords == this.hasChords &&
          other.searchTitles == this.searchTitles &&
          other.searchCreators == this.searchCreators &&
          other.searchOrigins == this.searchOrigins &&
          other.searchText == this.searchText &&
          other.searchContributors == this.searchContributors &&
          other.contribEmails == this.contribEmails);
}

class SongIndexCompanion extends UpdateCompanion<SongIndexRow> {
  final Value<String> songId;
  final Value<int> position;
  final Value<bool> hasChords;
  final Value<String> searchTitles;
  final Value<String> searchCreators;
  final Value<String> searchOrigins;
  final Value<String> searchText;
  final Value<String> searchContributors;
  final Value<String> contribEmails;
  final Value<int> rowid;
  const SongIndexCompanion({
    this.songId = const Value.absent(),
    this.position = const Value.absent(),
    this.hasChords = const Value.absent(),
    this.searchTitles = const Value.absent(),
    this.searchCreators = const Value.absent(),
    this.searchOrigins = const Value.absent(),
    this.searchText = const Value.absent(),
    this.searchContributors = const Value.absent(),
    this.contribEmails = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SongIndexCompanion.insert({
    required String songId,
    required int position,
    required bool hasChords,
    required String searchTitles,
    required String searchCreators,
    required String searchOrigins,
    required String searchText,
    required String searchContributors,
    required String contribEmails,
    this.rowid = const Value.absent(),
  }) : songId = Value(songId),
       position = Value(position),
       hasChords = Value(hasChords),
       searchTitles = Value(searchTitles),
       searchCreators = Value(searchCreators),
       searchOrigins = Value(searchOrigins),
       searchText = Value(searchText),
       searchContributors = Value(searchContributors),
       contribEmails = Value(contribEmails);
  static Insertable<SongIndexRow> custom({
    Expression<String>? songId,
    Expression<int>? position,
    Expression<bool>? hasChords,
    Expression<String>? searchTitles,
    Expression<String>? searchCreators,
    Expression<String>? searchOrigins,
    Expression<String>? searchText,
    Expression<String>? searchContributors,
    Expression<String>? contribEmails,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (songId != null) 'song_id': songId,
      if (position != null) 'position': position,
      if (hasChords != null) 'has_chords': hasChords,
      if (searchTitles != null) 'search_titles': searchTitles,
      if (searchCreators != null) 'search_creators': searchCreators,
      if (searchOrigins != null) 'search_origins': searchOrigins,
      if (searchText != null) 'search_text': searchText,
      if (searchContributors != null) 'search_contributors': searchContributors,
      if (contribEmails != null) 'contrib_emails': contribEmails,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SongIndexCompanion copyWith({
    Value<String>? songId,
    Value<int>? position,
    Value<bool>? hasChords,
    Value<String>? searchTitles,
    Value<String>? searchCreators,
    Value<String>? searchOrigins,
    Value<String>? searchText,
    Value<String>? searchContributors,
    Value<String>? contribEmails,
    Value<int>? rowid,
  }) {
    return SongIndexCompanion(
      songId: songId ?? this.songId,
      position: position ?? this.position,
      hasChords: hasChords ?? this.hasChords,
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
    if (songId.present) {
      map['song_id'] = Variable<String>(songId.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    if (hasChords.present) {
      map['has_chords'] = Variable<bool>(hasChords.value);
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
    return (StringBuffer('SongIndexCompanion(')
          ..write('songId: $songId, ')
          ..write('position: $position, ')
          ..write('hasChords: $hasChords, ')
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

class $SongPartsTable extends SongParts
    with TableInfo<$SongPartsTable, SongPartRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SongPartsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _songIdMeta = const VerificationMeta('songId');
  @override
  late final GeneratedColumn<String> songId = GeneratedColumn<String>(
    'song_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES songs (id) ON DELETE CASCADE',
    ),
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
  @override
  late final GeneratedColumnWithTypeConverter<SongPartKind, String> kind =
      GeneratedColumn<String>(
        'kind',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<SongPartKind>($SongPartsTable.$converterkind);
  static const VerificationMeta _partTextMeta = const VerificationMeta(
    'partText',
  );
  @override
  late final GeneratedColumn<String> partText = GeneratedColumn<String>(
    'text',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _chordsMeta = const VerificationMeta('chords');
  @override
  late final GeneratedColumn<String> chords = GeneratedColumn<String>(
    'chords',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _shiftMeta = const VerificationMeta('shift');
  @override
  late final GeneratedColumn<bool> shift = GeneratedColumn<bool>(
    'shift',
    aliasedName,
    true,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("shift" IN (0, 1))',
    ),
  );
  static const VerificationMeta _timesMeta = const VerificationMeta('times');
  @override
  late final GeneratedColumn<int> times = GeneratedColumn<int>(
    'times',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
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
  VerificationContext validateIntegrity(
    Insertable<SongPartRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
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
  Set<GeneratedColumn> get $primaryKey => {songId, position};
  @override
  SongPartRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SongPartRow(
      songId:
          attachedDatabase.typeMapping.read(
            DriftSqlType.string,
            data['${effectivePrefix}song_id'],
          )!,
      position:
          attachedDatabase.typeMapping.read(
            DriftSqlType.int,
            data['${effectivePrefix}position'],
          )!,
      kind: $SongPartsTable.$converterkind.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}kind'],
        )!,
      ),
      partText: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}text'],
      ),
      chords: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}chords'],
      ),
      shift: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}shift'],
      ),
      times: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}times'],
      ),
    );
  }

  @override
  $SongPartsTable createAlias(String alias) {
    return $SongPartsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<SongPartKind, String, String> $converterkind =
      const EnumNameConverter<SongPartKind>(SongPartKind.values);
  @override
  bool get withoutRowId => true;
}

class SongPartRow extends DataClass implements Insertable<SongPartRow> {
  final String songId;

  /// Kolejność w piosence.
  final int position;
  final SongPartKind kind;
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
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['song_id'] = Variable<String>(songId);
    map['position'] = Variable<int>(position);
    {
      map['kind'] = Variable<String>(
        $SongPartsTable.$converterkind.toSql(kind),
      );
    }
    if (!nullToAbsent || partText != null) {
      map['text'] = Variable<String>(partText);
    }
    if (!nullToAbsent || chords != null) {
      map['chords'] = Variable<String>(chords);
    }
    if (!nullToAbsent || shift != null) {
      map['shift'] = Variable<bool>(shift);
    }
    if (!nullToAbsent || times != null) {
      map['times'] = Variable<int>(times);
    }
    return map;
  }

  SongPartsCompanion toCompanion(bool nullToAbsent) {
    return SongPartsCompanion(
      songId: Value(songId),
      position: Value(position),
      kind: Value(kind),
      partText:
          partText == null && nullToAbsent
              ? const Value.absent()
              : Value(partText),
      chords:
          chords == null && nullToAbsent ? const Value.absent() : Value(chords),
      shift:
          shift == null && nullToAbsent ? const Value.absent() : Value(shift),
      times:
          times == null && nullToAbsent ? const Value.absent() : Value(times),
    );
  }

  factory SongPartRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SongPartRow(
      songId: serializer.fromJson<String>(json['songId']),
      position: serializer.fromJson<int>(json['position']),
      kind: $SongPartsTable.$converterkind.fromJson(
        serializer.fromJson<String>(json['kind']),
      ),
      partText: serializer.fromJson<String?>(json['partText']),
      chords: serializer.fromJson<String?>(json['chords']),
      shift: serializer.fromJson<bool?>(json['shift']),
      times: serializer.fromJson<int?>(json['times']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'songId': serializer.toJson<String>(songId),
      'position': serializer.toJson<int>(position),
      'kind': serializer.toJson<String>(
        $SongPartsTable.$converterkind.toJson(kind),
      ),
      'partText': serializer.toJson<String?>(partText),
      'chords': serializer.toJson<String?>(chords),
      'shift': serializer.toJson<bool?>(shift),
      'times': serializer.toJson<int?>(times),
    };
  }

  SongPartRow copyWith({
    String? songId,
    int? position,
    SongPartKind? kind,
    Value<String?> partText = const Value.absent(),
    Value<String?> chords = const Value.absent(),
    Value<bool?> shift = const Value.absent(),
    Value<int?> times = const Value.absent(),
  }) => SongPartRow(
    songId: songId ?? this.songId,
    position: position ?? this.position,
    kind: kind ?? this.kind,
    partText: partText.present ? partText.value : this.partText,
    chords: chords.present ? chords.value : this.chords,
    shift: shift.present ? shift.value : this.shift,
    times: times.present ? times.value : this.times,
  );
  SongPartRow copyWithCompanion(SongPartsCompanion data) {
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
      (other is SongPartRow &&
          other.songId == this.songId &&
          other.position == this.position &&
          other.kind == this.kind &&
          other.partText == this.partText &&
          other.chords == this.chords &&
          other.shift == this.shift &&
          other.times == this.times);
}

class SongPartsCompanion extends UpdateCompanion<SongPartRow> {
  final Value<String> songId;
  final Value<int> position;
  final Value<SongPartKind> kind;
  final Value<String?> partText;
  final Value<String?> chords;
  final Value<bool?> shift;
  final Value<int?> times;
  const SongPartsCompanion({
    this.songId = const Value.absent(),
    this.position = const Value.absent(),
    this.kind = const Value.absent(),
    this.partText = const Value.absent(),
    this.chords = const Value.absent(),
    this.shift = const Value.absent(),
    this.times = const Value.absent(),
  });
  SongPartsCompanion.insert({
    required String songId,
    required int position,
    required SongPartKind kind,
    this.partText = const Value.absent(),
    this.chords = const Value.absent(),
    this.shift = const Value.absent(),
    this.times = const Value.absent(),
  }) : songId = Value(songId),
       position = Value(position),
       kind = Value(kind);
  static Insertable<SongPartRow> custom({
    Expression<String>? songId,
    Expression<int>? position,
    Expression<String>? kind,
    Expression<String>? partText,
    Expression<String>? chords,
    Expression<bool>? shift,
    Expression<int>? times,
  }) {
    return RawValuesInsertable({
      if (songId != null) 'song_id': songId,
      if (position != null) 'position': position,
      if (kind != null) 'kind': kind,
      if (partText != null) 'text': partText,
      if (chords != null) 'chords': chords,
      if (shift != null) 'shift': shift,
      if (times != null) 'times': times,
    });
  }

  SongPartsCompanion copyWith({
    Value<String>? songId,
    Value<int>? position,
    Value<SongPartKind>? kind,
    Value<String?>? partText,
    Value<String?>? chords,
    Value<bool?>? shift,
    Value<int?>? times,
  }) {
    return SongPartsCompanion(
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
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (songId.present) {
      map['song_id'] = Variable<String>(songId.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(
        $SongPartsTable.$converterkind.toSql(kind.value),
      );
    }
    if (partText.present) {
      map['text'] = Variable<String>(partText.value);
    }
    if (chords.present) {
      map['chords'] = Variable<String>(chords.value);
    }
    if (shift.present) {
      map['shift'] = Variable<bool>(shift.value);
    }
    if (times.present) {
      map['times'] = Variable<int>(times.value);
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

class $SongContributorsTable extends SongContributors
    with TableInfo<$SongContributorsTable, SongContributorRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SongContributorsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _songIdMeta = const VerificationMeta('songId');
  @override
  late final GeneratedColumn<String> songId = GeneratedColumn<String>(
    'song_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES songs (id) ON DELETE CASCADE',
    ),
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
  static const VerificationMeta _emailRefMeta = const VerificationMeta(
    'emailRef',
  );
  @override
  late final GeneratedColumn<String> emailRef = GeneratedColumn<String>(
    'email_ref',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _userKeyRefMeta = const VerificationMeta(
    'userKeyRef',
  );
  @override
  late final GeneratedColumn<String> userKeyRef = GeneratedColumn<String>(
    'user_key_ref',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _personMeta = const VerificationMeta('person');
  @override
  late final GeneratedColumn<String> person = GeneratedColumn<String>(
    'person',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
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
  VerificationContext validateIntegrity(
    Insertable<SongContributorRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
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
  Set<GeneratedColumn> get $primaryKey => {songId, position};
  @override
  SongContributorRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SongContributorRow(
      songId:
          attachedDatabase.typeMapping.read(
            DriftSqlType.string,
            data['${effectivePrefix}song_id'],
          )!,
      position:
          attachedDatabase.typeMapping.read(
            DriftSqlType.int,
            data['${effectivePrefix}position'],
          )!,
      emailRef: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}email_ref'],
      ),
      userKeyRef: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_key_ref'],
      ),
      person: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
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

class SongContributorRow extends DataClass
    implements Insertable<SongContributorRow> {
  final String songId;
  final int position;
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
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['song_id'] = Variable<String>(songId);
    map['position'] = Variable<int>(position);
    if (!nullToAbsent || emailRef != null) {
      map['email_ref'] = Variable<String>(emailRef);
    }
    if (!nullToAbsent || userKeyRef != null) {
      map['user_key_ref'] = Variable<String>(userKeyRef);
    }
    if (!nullToAbsent || person != null) {
      map['person'] = Variable<String>(person);
    }
    return map;
  }

  SongContributorsCompanion toCompanion(bool nullToAbsent) {
    return SongContributorsCompanion(
      songId: Value(songId),
      position: Value(position),
      emailRef:
          emailRef == null && nullToAbsent
              ? const Value.absent()
              : Value(emailRef),
      userKeyRef:
          userKeyRef == null && nullToAbsent
              ? const Value.absent()
              : Value(userKeyRef),
      person:
          person == null && nullToAbsent ? const Value.absent() : Value(person),
    );
  }

  factory SongContributorRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SongContributorRow(
      songId: serializer.fromJson<String>(json['songId']),
      position: serializer.fromJson<int>(json['position']),
      emailRef: serializer.fromJson<String?>(json['emailRef']),
      userKeyRef: serializer.fromJson<String?>(json['userKeyRef']),
      person: serializer.fromJson<String?>(json['person']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'songId': serializer.toJson<String>(songId),
      'position': serializer.toJson<int>(position),
      'emailRef': serializer.toJson<String?>(emailRef),
      'userKeyRef': serializer.toJson<String?>(userKeyRef),
      'person': serializer.toJson<String?>(person),
    };
  }

  SongContributorRow copyWith({
    String? songId,
    int? position,
    Value<String?> emailRef = const Value.absent(),
    Value<String?> userKeyRef = const Value.absent(),
    Value<String?> person = const Value.absent(),
  }) => SongContributorRow(
    songId: songId ?? this.songId,
    position: position ?? this.position,
    emailRef: emailRef.present ? emailRef.value : this.emailRef,
    userKeyRef: userKeyRef.present ? userKeyRef.value : this.userKeyRef,
    person: person.present ? person.value : this.person,
  );
  SongContributorRow copyWithCompanion(SongContributorsCompanion data) {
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
      (other is SongContributorRow &&
          other.songId == this.songId &&
          other.position == this.position &&
          other.emailRef == this.emailRef &&
          other.userKeyRef == this.userKeyRef &&
          other.person == this.person);
}

class SongContributorsCompanion extends UpdateCompanion<SongContributorRow> {
  final Value<String> songId;
  final Value<int> position;
  final Value<String?> emailRef;
  final Value<String?> userKeyRef;
  final Value<String?> person;
  const SongContributorsCompanion({
    this.songId = const Value.absent(),
    this.position = const Value.absent(),
    this.emailRef = const Value.absent(),
    this.userKeyRef = const Value.absent(),
    this.person = const Value.absent(),
  });
  SongContributorsCompanion.insert({
    required String songId,
    required int position,
    this.emailRef = const Value.absent(),
    this.userKeyRef = const Value.absent(),
    this.person = const Value.absent(),
  }) : songId = Value(songId),
       position = Value(position);
  static Insertable<SongContributorRow> custom({
    Expression<String>? songId,
    Expression<int>? position,
    Expression<String>? emailRef,
    Expression<String>? userKeyRef,
    Expression<String>? person,
  }) {
    return RawValuesInsertable({
      if (songId != null) 'song_id': songId,
      if (position != null) 'position': position,
      if (emailRef != null) 'email_ref': emailRef,
      if (userKeyRef != null) 'user_key_ref': userKeyRef,
      if (person != null) 'person': person,
    });
  }

  SongContributorsCompanion copyWith({
    Value<String>? songId,
    Value<int>? position,
    Value<String?>? emailRef,
    Value<String?>? userKeyRef,
    Value<String?>? person,
  }) {
    return SongContributorsCompanion(
      songId: songId ?? this.songId,
      position: position ?? this.position,
      emailRef: emailRef ?? this.emailRef,
      userKeyRef: userKeyRef ?? this.userKeyRef,
      person: person ?? this.person,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (songId.present) {
      map['song_id'] = Variable<String>(songId.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    if (emailRef.present) {
      map['email_ref'] = Variable<String>(emailRef.value);
    }
    if (userKeyRef.present) {
      map['user_key_ref'] = Variable<String>(userKeyRef.value);
    }
    if (person.present) {
      map['person'] = Variable<String>(person.value);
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

class SongHeaderRow extends DataClass {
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
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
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
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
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

  SongHeaderRow copyWith({
    String? id,
    String? title,
    String? performers,
    String? tags,
    Value<String?> ytVideoId = const Value.absent(),
    bool? hasChords,
    int? position,
  }) => SongHeaderRow(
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
      (other is SongHeaderRow &&
          other.id == this.id &&
          other.title == this.title &&
          other.performers == this.performers &&
          other.tags == this.tags &&
          other.ytVideoId == this.ytVideoId &&
          other.hasChords == this.hasChords &&
          other.position == this.position);
}

class $SongHeadersView extends ViewInfo<$SongHeadersView, SongHeaderRow>
    implements HasResultSet {
  final String? _alias;
  @override
  final _$PublishedSongsDb attachedDatabase;
  $SongHeadersView(this.attachedDatabase, [this._alias]);
  $SongsTable get songs => attachedDatabase.songs.createAlias('t0');
  $SongIndexTable get songIndex => attachedDatabase.songIndex.createAlias('t1');
  @override
  List<GeneratedColumn> get $columns => [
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
  Map<SqlDialect, String>? get createViewStatements => null;
  @override
  $SongHeadersView get asDslTable => this;
  @override
  SongHeaderRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SongHeaderRow(
      id:
          attachedDatabase.typeMapping.read(
            DriftSqlType.string,
            data['${effectivePrefix}id'],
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
      position:
          attachedDatabase.typeMapping.read(
            DriftSqlType.int,
            data['${effectivePrefix}position'],
          )!,
    );
  }

  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    generatedAs: GeneratedAs(songs.id, false),
    type: DriftSqlType.string,
  );
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    generatedAs: GeneratedAs(songs.title, false),
    type: DriftSqlType.string,
  );
  late final GeneratedColumn<String> performers = GeneratedColumn<String>(
    'performers',
    aliasedName,
    false,
    generatedAs: GeneratedAs(songs.performers, false),
    type: DriftSqlType.string,
  );
  late final GeneratedColumn<String> tags = GeneratedColumn<String>(
    'tags',
    aliasedName,
    false,
    generatedAs: GeneratedAs(songs.tags, false),
    type: DriftSqlType.string,
  );
  late final GeneratedColumn<String> ytVideoId = GeneratedColumn<String>(
    'yt_video_id',
    aliasedName,
    true,
    generatedAs: GeneratedAs(songs.ytVideoId, false),
    type: DriftSqlType.string,
  );
  late final GeneratedColumn<bool> hasChords = GeneratedColumn<bool>(
    'has_chords',
    aliasedName,
    false,
    generatedAs: GeneratedAs(songIndex.hasChords, false),
    type: DriftSqlType.bool,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("has_chords" IN (0, 1))',
    ),
  );
  late final GeneratedColumn<int> position = GeneratedColumn<int>(
    'position',
    aliasedName,
    false,
    generatedAs: GeneratedAs(songIndex.position, false),
    type: DriftSqlType.int,
  );
  @override
  $SongHeadersView createAlias(String alias) {
    return $SongHeadersView(attachedDatabase, alias);
  }

  @override
  Query? get query => (attachedDatabase.selectOnly(songs)..addColumns(
    $columns,
  )).join([innerJoin(songIndex, songIndex.songId.equalsExp(songs.id))]);
  @override
  Set<String> get readTables => const {'songs', 'song_index'};
}

abstract class _$PublishedSongsDb extends GeneratedDatabase {
  _$PublishedSongsDb(QueryExecutor e) : super(e);
  $PublishedSongsDbManager get managers => $PublishedSongsDbManager(this);
  late final $SongsTable songs = $SongsTable(this);
  late final $SongIndexTable songIndex = $SongIndexTable(this);
  late final $SongPartsTable songParts = $SongPartsTable(this);
  late final $SongContributorsTable songContributors = $SongContributorsTable(
    this,
  );
  late final $PublishedSongsDbInfoTable publishedSongsDbInfo =
      $PublishedSongsDbInfoTable(this);
  late final $SongHeadersView songHeaders = $SongHeadersView(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    songs,
    songIndex,
    songParts,
    songContributors,
    publishedSongsDbInfo,
    songHeaders,
  ];
  @override
  StreamQueryUpdateRules get streamUpdateRules => const StreamQueryUpdateRules([
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'songs',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('song_index', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'songs',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('song_parts', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'songs',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('song_contributors', kind: UpdateKind.delete)],
    ),
  ]);
}

typedef $$SongsTableCreateCompanionBuilder =
    SongsCompanion Function({
      required String id,
      required String title,
      required String hidTitles,
      required String authors,
      required String composers,
      required String performers,
      required String tags,
      required String origins,
      Value<String?> releaseDate,
      required bool showRelDateMonth,
      required bool showRelDateDay,
      Value<String?> ytVideoId,
      Value<String?> contributorEmail,
      Value<String?> contributionDate,
      Value<String?> contributionRulesVersion,
      Value<int> rowid,
    });
typedef $$SongsTableUpdateCompanionBuilder =
    SongsCompanion Function({
      Value<String> id,
      Value<String> title,
      Value<String> hidTitles,
      Value<String> authors,
      Value<String> composers,
      Value<String> performers,
      Value<String> tags,
      Value<String> origins,
      Value<String?> releaseDate,
      Value<bool> showRelDateMonth,
      Value<bool> showRelDateDay,
      Value<String?> ytVideoId,
      Value<String?> contributorEmail,
      Value<String?> contributionDate,
      Value<String?> contributionRulesVersion,
      Value<int> rowid,
    });

final class $$SongsTableReferences
    extends BaseReferences<_$PublishedSongsDb, $SongsTable, SongRow> {
  $$SongsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$SongIndexTable, List<SongIndexRow>>
  _songIndexRefsTable(_$PublishedSongsDb db) => MultiTypedResultKey.fromTable(
    db.songIndex,
    aliasName: 'songs__id__song_index__song_id',
  );

  $$SongIndexTableProcessedTableManager get songIndexRefs {
    final manager = $$SongIndexTableTableManager(
      $_db,
      $_db.songIndex,
    ).filter((f) => f.songId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_songIndexRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$SongPartsTable, List<SongPartRow>>
  _songPartsRefsTable(_$PublishedSongsDb db) => MultiTypedResultKey.fromTable(
    db.songParts,
    aliasName: 'songs__id__song_parts__song_id',
  );

  $$SongPartsTableProcessedTableManager get songPartsRefs {
    final manager = $$SongPartsTableTableManager(
      $_db,
      $_db.songParts,
    ).filter((f) => f.songId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_songPartsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$SongContributorsTable, List<SongContributorRow>>
  _songContributorsRefsTable(_$PublishedSongsDb db) =>
      MultiTypedResultKey.fromTable(
        db.songContributors,
        aliasName: 'songs__id__song_contributors__song_id',
      );

  $$SongContributorsTableProcessedTableManager get songContributorsRefs {
    final manager = $$SongContributorsTableTableManager(
      $_db,
      $_db.songContributors,
    ).filter((f) => f.songId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _songContributorsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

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

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get hidTitles => $composableBuilder(
    column: $table.hidTitles,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get authors => $composableBuilder(
    column: $table.authors,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get composers => $composableBuilder(
    column: $table.composers,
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

  ColumnFilters<String> get origins => $composableBuilder(
    column: $table.origins,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get releaseDate => $composableBuilder(
    column: $table.releaseDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get showRelDateMonth => $composableBuilder(
    column: $table.showRelDateMonth,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get showRelDateDay => $composableBuilder(
    column: $table.showRelDateDay,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get ytVideoId => $composableBuilder(
    column: $table.ytVideoId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get contributorEmail => $composableBuilder(
    column: $table.contributorEmail,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get contributionDate => $composableBuilder(
    column: $table.contributionDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get contributionRulesVersion => $composableBuilder(
    column: $table.contributionRulesVersion,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> songIndexRefs(
    Expression<bool> Function($$SongIndexTableFilterComposer f) f,
  ) {
    final $$SongIndexTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.songIndex,
      getReferencedColumn: (t) => t.songId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SongIndexTableFilterComposer(
            $db: $db,
            $table: $db.songIndex,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> songPartsRefs(
    Expression<bool> Function($$SongPartsTableFilterComposer f) f,
  ) {
    final $$SongPartsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.songParts,
      getReferencedColumn: (t) => t.songId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SongPartsTableFilterComposer(
            $db: $db,
            $table: $db.songParts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> songContributorsRefs(
    Expression<bool> Function($$SongContributorsTableFilterComposer f) f,
  ) {
    final $$SongContributorsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.songContributors,
      getReferencedColumn: (t) => t.songId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SongContributorsTableFilterComposer(
            $db: $db,
            $table: $db.songContributors,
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

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get hidTitles => $composableBuilder(
    column: $table.hidTitles,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get authors => $composableBuilder(
    column: $table.authors,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get composers => $composableBuilder(
    column: $table.composers,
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

  ColumnOrderings<String> get origins => $composableBuilder(
    column: $table.origins,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get releaseDate => $composableBuilder(
    column: $table.releaseDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get showRelDateMonth => $composableBuilder(
    column: $table.showRelDateMonth,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get showRelDateDay => $composableBuilder(
    column: $table.showRelDateDay,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get ytVideoId => $composableBuilder(
    column: $table.ytVideoId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get contributorEmail => $composableBuilder(
    column: $table.contributorEmail,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get contributionDate => $composableBuilder(
    column: $table.contributionDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get contributionRulesVersion => $composableBuilder(
    column: $table.contributionRulesVersion,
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

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get hidTitles =>
      $composableBuilder(column: $table.hidTitles, builder: (column) => column);

  GeneratedColumn<String> get authors =>
      $composableBuilder(column: $table.authors, builder: (column) => column);

  GeneratedColumn<String> get composers =>
      $composableBuilder(column: $table.composers, builder: (column) => column);

  GeneratedColumn<String> get performers => $composableBuilder(
    column: $table.performers,
    builder: (column) => column,
  );

  GeneratedColumn<String> get tags =>
      $composableBuilder(column: $table.tags, builder: (column) => column);

  GeneratedColumn<String> get origins =>
      $composableBuilder(column: $table.origins, builder: (column) => column);

  GeneratedColumn<String> get releaseDate => $composableBuilder(
    column: $table.releaseDate,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get showRelDateMonth => $composableBuilder(
    column: $table.showRelDateMonth,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get showRelDateDay => $composableBuilder(
    column: $table.showRelDateDay,
    builder: (column) => column,
  );

  GeneratedColumn<String> get ytVideoId =>
      $composableBuilder(column: $table.ytVideoId, builder: (column) => column);

  GeneratedColumn<String> get contributorEmail => $composableBuilder(
    column: $table.contributorEmail,
    builder: (column) => column,
  );

  GeneratedColumn<String> get contributionDate => $composableBuilder(
    column: $table.contributionDate,
    builder: (column) => column,
  );

  GeneratedColumn<String> get contributionRulesVersion => $composableBuilder(
    column: $table.contributionRulesVersion,
    builder: (column) => column,
  );

  Expression<T> songIndexRefs<T extends Object>(
    Expression<T> Function($$SongIndexTableAnnotationComposer a) f,
  ) {
    final $$SongIndexTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.songIndex,
      getReferencedColumn: (t) => t.songId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SongIndexTableAnnotationComposer(
            $db: $db,
            $table: $db.songIndex,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> songPartsRefs<T extends Object>(
    Expression<T> Function($$SongPartsTableAnnotationComposer a) f,
  ) {
    final $$SongPartsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.songParts,
      getReferencedColumn: (t) => t.songId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SongPartsTableAnnotationComposer(
            $db: $db,
            $table: $db.songParts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> songContributorsRefs<T extends Object>(
    Expression<T> Function($$SongContributorsTableAnnotationComposer a) f,
  ) {
    final $$SongContributorsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.songContributors,
      getReferencedColumn: (t) => t.songId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SongContributorsTableAnnotationComposer(
            $db: $db,
            $table: $db.songContributors,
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
        RootTableManager<
          _$PublishedSongsDb,
          $SongsTable,
          SongRow,
          $$SongsTableFilterComposer,
          $$SongsTableOrderingComposer,
          $$SongsTableAnnotationComposer,
          $$SongsTableCreateCompanionBuilder,
          $$SongsTableUpdateCompanionBuilder,
          (SongRow, $$SongsTableReferences),
          SongRow,
          PrefetchHooks Function({
            bool songIndexRefs,
            bool songPartsRefs,
            bool songContributorsRefs,
          })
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
                Value<String> title = const Value.absent(),
                Value<String> hidTitles = const Value.absent(),
                Value<String> authors = const Value.absent(),
                Value<String> composers = const Value.absent(),
                Value<String> performers = const Value.absent(),
                Value<String> tags = const Value.absent(),
                Value<String> origins = const Value.absent(),
                Value<String?> releaseDate = const Value.absent(),
                Value<bool> showRelDateMonth = const Value.absent(),
                Value<bool> showRelDateDay = const Value.absent(),
                Value<String?> ytVideoId = const Value.absent(),
                Value<String?> contributorEmail = const Value.absent(),
                Value<String?> contributionDate = const Value.absent(),
                Value<String?> contributionRulesVersion = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SongsCompanion(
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
                Value<String?> releaseDate = const Value.absent(),
                required bool showRelDateMonth,
                required bool showRelDateDay,
                Value<String?> ytVideoId = const Value.absent(),
                Value<String?> contributorEmail = const Value.absent(),
                Value<String?> contributionDate = const Value.absent(),
                Value<String?> contributionRulesVersion = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SongsCompanion.insert(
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
                          e.readTable<$SongsTable, SongRow>(table),
                          $$SongsTableReferences(db, table, e),
                        ),
                      )
                      .toList(),
          prefetchHooksCallback: ({
            songIndexRefs = false,
            songPartsRefs = false,
            songContributorsRefs = false,
          }) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [
                if (songIndexRefs) db.songIndex,
                if (songPartsRefs) db.songParts,
                if (songContributorsRefs) db.songContributors,
              ],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (songIndexRefs)
                    await $_getPrefetchedDataByColumns<
                      SongRow,
                      $SongsTable,
                      SongIndexRow,
                      $SongIndexTable
                    >(
                      currentTable: table,
                      referencedTable: $$SongsTableReferences
                          ._songIndexRefsTable(db),
                      managerFromTypedResult:
                          (p0) =>
                              $$SongsTableReferences(
                                db,
                                table,
                                p0,
                              ).songIndexRefs,
                      currentColumn: 'id',
                      referencedColumn: 'song_id',
                      typedResults: items,
                    ),
                  if (songPartsRefs)
                    await $_getPrefetchedDataByColumns<
                      SongRow,
                      $SongsTable,
                      SongPartRow,
                      $SongPartsTable
                    >(
                      currentTable: table,
                      referencedTable: $$SongsTableReferences
                          ._songPartsRefsTable(db),
                      managerFromTypedResult:
                          (p0) =>
                              $$SongsTableReferences(
                                db,
                                table,
                                p0,
                              ).songPartsRefs,
                      currentColumn: 'id',
                      referencedColumn: 'song_id',
                      typedResults: items,
                    ),
                  if (songContributorsRefs)
                    await $_getPrefetchedDataByColumns<
                      SongRow,
                      $SongsTable,
                      SongContributorRow,
                      $SongContributorsTable
                    >(
                      currentTable: table,
                      referencedTable: $$SongsTableReferences
                          ._songContributorsRefsTable(db),
                      managerFromTypedResult:
                          (p0) =>
                              $$SongsTableReferences(
                                db,
                                table,
                                p0,
                              ).songContributorsRefs,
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
    ProcessedTableManager<
      _$PublishedSongsDb,
      $SongsTable,
      SongRow,
      $$SongsTableFilterComposer,
      $$SongsTableOrderingComposer,
      $$SongsTableAnnotationComposer,
      $$SongsTableCreateCompanionBuilder,
      $$SongsTableUpdateCompanionBuilder,
      (SongRow, $$SongsTableReferences),
      SongRow,
      PrefetchHooks Function({
        bool songIndexRefs,
        bool songPartsRefs,
        bool songContributorsRefs,
      })
    >;
typedef $$SongIndexTableCreateCompanionBuilder =
    SongIndexCompanion Function({
      required String songId,
      required int position,
      required bool hasChords,
      required String searchTitles,
      required String searchCreators,
      required String searchOrigins,
      required String searchText,
      required String searchContributors,
      required String contribEmails,
      Value<int> rowid,
    });
typedef $$SongIndexTableUpdateCompanionBuilder =
    SongIndexCompanion Function({
      Value<String> songId,
      Value<int> position,
      Value<bool> hasChords,
      Value<String> searchTitles,
      Value<String> searchCreators,
      Value<String> searchOrigins,
      Value<String> searchText,
      Value<String> searchContributors,
      Value<String> contribEmails,
      Value<int> rowid,
    });

final class $$SongIndexTableReferences
    extends BaseReferences<_$PublishedSongsDb, $SongIndexTable, SongIndexRow> {
  $$SongIndexTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $SongsTable _songIdTable(_$PublishedSongsDb db) =>
      db.songs.createAlias('song_index__song_id__songs__id');

  $$SongsTableProcessedTableManager get songId {
    final $_column = $_itemColumn<String>('song_id')!;

    final manager = $$SongsTableTableManager(
      $_db,
      $_db.songs,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_songIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$SongIndexTableFilterComposer
    extends Composer<_$PublishedSongsDb, $SongIndexTable> {
  $$SongIndexTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get hasChords => $composableBuilder(
    column: $table.hasChords,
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

  $$SongsTableFilterComposer get songId {
    final $$SongsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.songId,
      referencedTable: $db.songs,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SongsTableFilterComposer(
            $db: $db,
            $table: $db.songs,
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
    extends Composer<_$PublishedSongsDb, $SongIndexTable> {
  $$SongIndexTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get hasChords => $composableBuilder(
    column: $table.hasChords,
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

  $$SongsTableOrderingComposer get songId {
    final $$SongsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.songId,
      referencedTable: $db.songs,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SongsTableOrderingComposer(
            $db: $db,
            $table: $db.songs,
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
    extends Composer<_$PublishedSongsDb, $SongIndexTable> {
  $$SongIndexTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => column);

  GeneratedColumn<bool> get hasChords =>
      $composableBuilder(column: $table.hasChords, builder: (column) => column);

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

  $$SongsTableAnnotationComposer get songId {
    final $$SongsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.songId,
      referencedTable: $db.songs,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SongsTableAnnotationComposer(
            $db: $db,
            $table: $db.songs,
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
        RootTableManager<
          _$PublishedSongsDb,
          $SongIndexTable,
          SongIndexRow,
          $$SongIndexTableFilterComposer,
          $$SongIndexTableOrderingComposer,
          $$SongIndexTableAnnotationComposer,
          $$SongIndexTableCreateCompanionBuilder,
          $$SongIndexTableUpdateCompanionBuilder,
          (SongIndexRow, $$SongIndexTableReferences),
          SongIndexRow,
          PrefetchHooks Function({bool songId})
        > {
  $$SongIndexTableTableManager(_$PublishedSongsDb db, $SongIndexTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer:
              () => $$SongIndexTableFilterComposer($db: db, $table: table),
          createOrderingComposer:
              () => $$SongIndexTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer:
              () => $$SongIndexTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> songId = const Value.absent(),
                Value<int> position = const Value.absent(),
                Value<bool> hasChords = const Value.absent(),
                Value<String> searchTitles = const Value.absent(),
                Value<String> searchCreators = const Value.absent(),
                Value<String> searchOrigins = const Value.absent(),
                Value<String> searchText = const Value.absent(),
                Value<String> searchContributors = const Value.absent(),
                Value<String> contribEmails = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SongIndexCompanion(
                songId: songId,
                position: position,
                hasChords: hasChords,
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
                required String songId,
                required int position,
                required bool hasChords,
                required String searchTitles,
                required String searchCreators,
                required String searchOrigins,
                required String searchText,
                required String searchContributors,
                required String contribEmails,
                Value<int> rowid = const Value.absent(),
              }) => SongIndexCompanion.insert(
                songId: songId,
                position: position,
                hasChords: hasChords,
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
                          e.readTable<$SongIndexTable, SongIndexRow>(table),
                          $$SongIndexTableReferences(db, table, e),
                        ),
                      )
                      .toList(),
          prefetchHooksCallback: ({songId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins: <
                T extends TableManagerState<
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
                            referencedTable: $$SongIndexTableReferences
                                ._songIdTable(db),
                            referencedColumn:
                                $$SongIndexTableReferences._songIdTable(db).id,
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
    ProcessedTableManager<
      _$PublishedSongsDb,
      $SongIndexTable,
      SongIndexRow,
      $$SongIndexTableFilterComposer,
      $$SongIndexTableOrderingComposer,
      $$SongIndexTableAnnotationComposer,
      $$SongIndexTableCreateCompanionBuilder,
      $$SongIndexTableUpdateCompanionBuilder,
      (SongIndexRow, $$SongIndexTableReferences),
      SongIndexRow,
      PrefetchHooks Function({bool songId})
    >;
typedef $$SongPartsTableCreateCompanionBuilder =
    SongPartsCompanion Function({
      required String songId,
      required int position,
      required SongPartKind kind,
      Value<String?> partText,
      Value<String?> chords,
      Value<bool?> shift,
      Value<int?> times,
    });
typedef $$SongPartsTableUpdateCompanionBuilder =
    SongPartsCompanion Function({
      Value<String> songId,
      Value<int> position,
      Value<SongPartKind> kind,
      Value<String?> partText,
      Value<String?> chords,
      Value<bool?> shift,
      Value<int?> times,
    });

final class $$SongPartsTableReferences
    extends BaseReferences<_$PublishedSongsDb, $SongPartsTable, SongPartRow> {
  $$SongPartsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $SongsTable _songIdTable(_$PublishedSongsDb db) =>
      db.songs.createAlias('song_parts__song_id__songs__id');

  $$SongsTableProcessedTableManager get songId {
    final $_column = $_itemColumn<String>('song_id')!;

    final manager = $$SongsTableTableManager(
      $_db,
      $_db.songs,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_songIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$SongPartsTableFilterComposer
    extends Composer<_$PublishedSongsDb, $SongPartsTable> {
  $$SongPartsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<SongPartKind, SongPartKind, String> get kind =>
      $composableBuilder(
        column: $table.kind,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<String> get partText => $composableBuilder(
    column: $table.partText,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get chords => $composableBuilder(
    column: $table.chords,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get shift => $composableBuilder(
    column: $table.shift,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get times => $composableBuilder(
    column: $table.times,
    builder: (column) => ColumnFilters(column),
  );

  $$SongsTableFilterComposer get songId {
    final $$SongsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.songId,
      referencedTable: $db.songs,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SongsTableFilterComposer(
            $db: $db,
            $table: $db.songs,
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
    extends Composer<_$PublishedSongsDb, $SongPartsTable> {
  $$SongPartsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get partText => $composableBuilder(
    column: $table.partText,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get chords => $composableBuilder(
    column: $table.chords,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get shift => $composableBuilder(
    column: $table.shift,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get times => $composableBuilder(
    column: $table.times,
    builder: (column) => ColumnOrderings(column),
  );

  $$SongsTableOrderingComposer get songId {
    final $$SongsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.songId,
      referencedTable: $db.songs,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SongsTableOrderingComposer(
            $db: $db,
            $table: $db.songs,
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
    extends Composer<_$PublishedSongsDb, $SongPartsTable> {
  $$SongPartsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => column);

  GeneratedColumnWithTypeConverter<SongPartKind, String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get partText =>
      $composableBuilder(column: $table.partText, builder: (column) => column);

  GeneratedColumn<String> get chords =>
      $composableBuilder(column: $table.chords, builder: (column) => column);

  GeneratedColumn<bool> get shift =>
      $composableBuilder(column: $table.shift, builder: (column) => column);

  GeneratedColumn<int> get times =>
      $composableBuilder(column: $table.times, builder: (column) => column);

  $$SongsTableAnnotationComposer get songId {
    final $$SongsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.songId,
      referencedTable: $db.songs,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SongsTableAnnotationComposer(
            $db: $db,
            $table: $db.songs,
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
        RootTableManager<
          _$PublishedSongsDb,
          $SongPartsTable,
          SongPartRow,
          $$SongPartsTableFilterComposer,
          $$SongPartsTableOrderingComposer,
          $$SongPartsTableAnnotationComposer,
          $$SongPartsTableCreateCompanionBuilder,
          $$SongPartsTableUpdateCompanionBuilder,
          (SongPartRow, $$SongPartsTableReferences),
          SongPartRow,
          PrefetchHooks Function({bool songId})
        > {
  $$SongPartsTableTableManager(_$PublishedSongsDb db, $SongPartsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer:
              () => $$SongPartsTableFilterComposer($db: db, $table: table),
          createOrderingComposer:
              () => $$SongPartsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer:
              () => $$SongPartsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> songId = const Value.absent(),
                Value<int> position = const Value.absent(),
                Value<SongPartKind> kind = const Value.absent(),
                Value<String?> partText = const Value.absent(),
                Value<String?> chords = const Value.absent(),
                Value<bool?> shift = const Value.absent(),
                Value<int?> times = const Value.absent(),
              }) => SongPartsCompanion(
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
                required SongPartKind kind,
                Value<String?> partText = const Value.absent(),
                Value<String?> chords = const Value.absent(),
                Value<bool?> shift = const Value.absent(),
                Value<int?> times = const Value.absent(),
              }) => SongPartsCompanion.insert(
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
                          e.readTable<$SongPartsTable, SongPartRow>(table),
                          $$SongPartsTableReferences(db, table, e),
                        ),
                      )
                      .toList(),
          prefetchHooksCallback: ({songId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins: <
                T extends TableManagerState<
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
                            referencedTable: $$SongPartsTableReferences
                                ._songIdTable(db),
                            referencedColumn:
                                $$SongPartsTableReferences._songIdTable(db).id,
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
    ProcessedTableManager<
      _$PublishedSongsDb,
      $SongPartsTable,
      SongPartRow,
      $$SongPartsTableFilterComposer,
      $$SongPartsTableOrderingComposer,
      $$SongPartsTableAnnotationComposer,
      $$SongPartsTableCreateCompanionBuilder,
      $$SongPartsTableUpdateCompanionBuilder,
      (SongPartRow, $$SongPartsTableReferences),
      SongPartRow,
      PrefetchHooks Function({bool songId})
    >;
typedef $$SongContributorsTableCreateCompanionBuilder =
    SongContributorsCompanion Function({
      required String songId,
      required int position,
      Value<String?> emailRef,
      Value<String?> userKeyRef,
      Value<String?> person,
    });
typedef $$SongContributorsTableUpdateCompanionBuilder =
    SongContributorsCompanion Function({
      Value<String> songId,
      Value<int> position,
      Value<String?> emailRef,
      Value<String?> userKeyRef,
      Value<String?> person,
    });

final class $$SongContributorsTableReferences
    extends
        BaseReferences<
          _$PublishedSongsDb,
          $SongContributorsTable,
          SongContributorRow
        > {
  $$SongContributorsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $SongsTable _songIdTable(_$PublishedSongsDb db) =>
      db.songs.createAlias('song_contributors__song_id__songs__id');

  $$SongsTableProcessedTableManager get songId {
    final $_column = $_itemColumn<String>('song_id')!;

    final manager = $$SongsTableTableManager(
      $_db,
      $_db.songs,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_songIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$SongContributorsTableFilterComposer
    extends Composer<_$PublishedSongsDb, $SongContributorsTable> {
  $$SongContributorsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get emailRef => $composableBuilder(
    column: $table.emailRef,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get userKeyRef => $composableBuilder(
    column: $table.userKeyRef,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get person => $composableBuilder(
    column: $table.person,
    builder: (column) => ColumnFilters(column),
  );

  $$SongsTableFilterComposer get songId {
    final $$SongsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.songId,
      referencedTable: $db.songs,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SongsTableFilterComposer(
            $db: $db,
            $table: $db.songs,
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
    extends Composer<_$PublishedSongsDb, $SongContributorsTable> {
  $$SongContributorsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get emailRef => $composableBuilder(
    column: $table.emailRef,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get userKeyRef => $composableBuilder(
    column: $table.userKeyRef,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get person => $composableBuilder(
    column: $table.person,
    builder: (column) => ColumnOrderings(column),
  );

  $$SongsTableOrderingComposer get songId {
    final $$SongsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.songId,
      referencedTable: $db.songs,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SongsTableOrderingComposer(
            $db: $db,
            $table: $db.songs,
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
    extends Composer<_$PublishedSongsDb, $SongContributorsTable> {
  $$SongContributorsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => column);

  GeneratedColumn<String> get emailRef =>
      $composableBuilder(column: $table.emailRef, builder: (column) => column);

  GeneratedColumn<String> get userKeyRef => $composableBuilder(
    column: $table.userKeyRef,
    builder: (column) => column,
  );

  GeneratedColumn<String> get person =>
      $composableBuilder(column: $table.person, builder: (column) => column);

  $$SongsTableAnnotationComposer get songId {
    final $$SongsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.songId,
      referencedTable: $db.songs,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SongsTableAnnotationComposer(
            $db: $db,
            $table: $db.songs,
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
        RootTableManager<
          _$PublishedSongsDb,
          $SongContributorsTable,
          SongContributorRow,
          $$SongContributorsTableFilterComposer,
          $$SongContributorsTableOrderingComposer,
          $$SongContributorsTableAnnotationComposer,
          $$SongContributorsTableCreateCompanionBuilder,
          $$SongContributorsTableUpdateCompanionBuilder,
          (SongContributorRow, $$SongContributorsTableReferences),
          SongContributorRow,
          PrefetchHooks Function({bool songId})
        > {
  $$SongContributorsTableTableManager(
    _$PublishedSongsDb db,
    $SongContributorsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer:
              () =>
                  $$SongContributorsTableFilterComposer($db: db, $table: table),
          createOrderingComposer:
              () => $$SongContributorsTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer:
              () => $$SongContributorsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> songId = const Value.absent(),
                Value<int> position = const Value.absent(),
                Value<String?> emailRef = const Value.absent(),
                Value<String?> userKeyRef = const Value.absent(),
                Value<String?> person = const Value.absent(),
              }) => SongContributorsCompanion(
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
                Value<String?> emailRef = const Value.absent(),
                Value<String?> userKeyRef = const Value.absent(),
                Value<String?> person = const Value.absent(),
              }) => SongContributorsCompanion.insert(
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
                            $SongContributorsTable,
                            SongContributorRow
                          >(table),
                          $$SongContributorsTableReferences(db, table, e),
                        ),
                      )
                      .toList(),
          prefetchHooksCallback: ({songId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins: <
                T extends TableManagerState<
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
                            referencedTable: $$SongContributorsTableReferences
                                ._songIdTable(db),
                            referencedColumn:
                                $$SongContributorsTableReferences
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
    ProcessedTableManager<
      _$PublishedSongsDb,
      $SongContributorsTable,
      SongContributorRow,
      $$SongContributorsTableFilterComposer,
      $$SongContributorsTableOrderingComposer,
      $$SongContributorsTableAnnotationComposer,
      $$SongContributorsTableCreateCompanionBuilder,
      $$SongContributorsTableUpdateCompanionBuilder,
      (SongContributorRow, $$SongContributorsTableReferences),
      SongContributorRow,
      PrefetchHooks Function({bool songId})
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
  $$SongIndexTableTableManager get songIndex =>
      $$SongIndexTableTableManager(_db, _db.songIndex);
  $$SongPartsTableTableManager get songParts =>
      $$SongPartsTableTableManager(_db, _db.songParts);
  $$SongContributorsTableTableManager get songContributors =>
      $$SongContributorsTableTableManager(_db, _db.songContributors);
  $$PublishedSongsDbInfoTableTableManager get publishedSongsDbInfo =>
      $$PublishedSongsDbInfoTableTableManager(_db, _db.publishedSongsDbInfo);
}
