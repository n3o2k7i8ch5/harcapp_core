// Bez Fluttera: z tego liczy treść piosenki także generator śpiewnika
// (`tool/published_songs.dart`).

/// Wcięcie linii przesuniętej części (`shift`).
const String kSongTabChar = '   ';

/// Klucze mapy piosenki (JSON/YAML).
abstract final class SongKeys{

  static const String PARAM_TITLE = 'title';
  static const String PARAM_HID_TITLES = 'hid_titles';
  /// Pochodzenie ([SongOrigin]): z bajki, z filmu, przeróbka… Bez klucza,
  /// gdy go nie ma — tak jest u prawie każdej piosenki.
  static const String PARAM_ORIGINS = 'origins';
  static const String PARAM_TEXT_AUTHORS = 'text_authors';
  static const String PARAM_PERFORMERS = 'performers';
  static const String PARAM_COMPOSERS = 'composers';
  static const String PARAM_REL_DATE = 'release_date';
  static const String PARAM_SHOW_REL_DATE_MONTH = 'show_rel_date_month';
  static const String PARAM_SHOW_REL_DATE_DAY = 'show_rel_date_day';
  static const String PARAM_YT_VIDEO_ID = 'yt_video_id';
  static const String PARAM_CONTRIB_REFS = 'add_pers';
  static const String PARAM_CONTRIBUTOR_DATA = 'contributor_data';
  static const String PARAM_TAGS = 'tags';
  /// Ślad piosenkomatu: uwagi do przeglądu. Tylko w plikach roboczych
  /// narzędzia — do bazy piosenek to pole nie trafia.
  static const String PARAM_PIOSENKOMAT = 'piosenkomat';
  /// Id piosenki, z której ta powstała przez edycję. Pamięć o pierwowzorze
  /// w piosence własnej: edytor startuje od kopii bez id, więc bez tego pola
  /// link do źródła ginie w pierwszym kroku. Do bazy piosenek nie trafia —
  /// zdejmuje je `review --push` piosenkomatu, składając `final-*`.
  static const String PARAM_BASED_ON_SONG_ID = 'based_on_song_id';
  /// Format zapisu części (`SongFormat`): `{name: column, version: 1}`
  /// albo `{name: inline, version: 1}`. Bez klucza — `column` (zapis sprzed
  /// formatów; YAML klucza wymaga).
  static const String PARAM_FORMAT = 'format';
  static const String PARAM_FORMAT_NAME = 'name';
  static const String PARAM_FORMAT_VERSION = 'version';
  /// Refren: `text`, `chords`, `shift` (w formacie `inline` bez `chords`).
  static const String PARAM_REFREN = 'refren';
  /// Części w kolejności śpiewania: `text`, `chords` (w formacie `inline`
  /// bez), `shift` albo `refren` — ile razy refren.
  static const String PARAM_PARTS = 'parts';

  // Klucze części i refrenu.
  /// W formacie `inline` tekst z chwytami w nawiasach (`InlineBlock`).
  static const String PARAM_PART_TEXT = 'text';
  static const String PARAM_PART_CHORDS = 'chords';
  static const String PARAM_PART_SHIFT = 'shift';
  /// W części: ile razy w tym miejscu śpiewa się refren.
  static const String PARAM_PART_REFREN = 'refren';

}

/// Lista napisów z mapy piosenki, odporna na śmieci w danych: `null` i wpisy
/// innego typu wypadają (`performers: [null]` przychodzi z najstarszej wersji
/// apki).
List<String> songStrings(Object? list) => [
  if(list is List)
    for(final item in list)
      if(item is String) item
];
