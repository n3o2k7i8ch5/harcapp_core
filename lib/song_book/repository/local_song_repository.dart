import '../own_songs/own_songs_store.dart';
import '../published_songs/published_songs_store.dart';
import '../song_content.dart';
import '../song_header.dart';
import '../song_pool.dart';
import 'song_repository.dart';

/// [SongRepository] składające dwa niezależne źródła: opublikowany śpiewnik
/// ([PublishedSongsStore], tylko do odczytu) i własne piosenki użytkownika
/// ([OwnSongsStore], odczyt i zapis).
class LocalSongRepository implements SongRepository{

  final PublishedSongsStore? _published;
  final OwnSongsStore _own;

  LocalSongRepository({
    PublishedSongsStore? published,
    OwnSongsStore? own,
  }): _published = published, _own = own ?? EmptyOwnSongsStore();

  @override
  List<String> get errors => List.unmodifiable([
    ...?_published?.errors,
    ..._own.errors,
  ]);

  @override
  Future<void> open() async {
    await _published?.open();
    await _own.open();
  }

  @override
  Future<void> close() async {
    await _published?.close();
    await _own.close();
  }

  @override
  List<SongHeader> headers(SongPool pool) => switch(pool){
    SongPool.own => _own.headers,
    SongPool.official || SongPool.hidden => _published?.headers(pool) ?? const [],
  };

  @override
  SongHeader? header(String id) => _own.header(id) ?? _published?.header(id);

  @override
  Future<String?> code(String id) async =>
      await _own.code(id) ?? await _published?.code(id);

  @override
  Future<SongContent?> content(String id) async =>
      await _own.content(id) ?? await _published?.content(id);

  @override
  Future<Map<String, String>> allCodes(SongPool pool) async => switch(pool){
    SongPool.own => await _own.allCodes(),
    SongPool.official || SongPool.hidden => await _published?.allCodes(pool) ?? {},
  };

  @override
  Future<Set<String>> idsWithText(String searchablePhrase, {Set<SongPool>? pools}) async {
    final Set<SongPool> searched = pools ?? SongPool.values.toSet();
    final Set<String> result = {};
    final PublishedSongsStore? published = _published;
    if(published != null)
      result.addAll(await published.idsWithText(searchablePhrase, pools: searched));
    if(searched.contains(SongPool.own))
      result.addAll(await _own.idsWithText(searchablePhrase));
    return result;
  }

  @override
  Future<SongHeader> saveOwn(String id, String code) => _own.save(id, code);

  @override
  Future<List<SongHeader>> saveOwnAll(Map<String, String> codes) => _own.saveAll(codes);

  @override
  Future<bool> deleteOwn(String id) => _own.delete(id);

}
