import 'package:harcapp_core/values/people/contributor_ref.dart';

import '../song_content.dart';
import '../song_header.dart';
import '../song_search_fields.dart';

/// Źródło własnych piosenek użytkownika (odczyt i zapis).
abstract class OwnSongsStore{

  Future<void> open();

  Future<void> close();

  /// Id piosenek, których nie dało się odczytać przy [open].
  List<String> get errors;

  /// Nagłówki własnych piosenek, alfabetycznie po tytule.
  List<SongHeader> get headers;

  SongHeader? header(String id);

  Future<String?> code(String id);

  Future<SongContent?> content(String id);

  /// Kody wszystkich własnych piosenek w kolejności [headers]: id → kod.
  Future<Map<String, String>> allCodes();

  /// Id własnych piosenek, których słowa zawierają [searchablePhrase].
  Future<Set<String>> idsWithText(String searchablePhrase);

  /// Własne piosenki pasujące do [searchablePhrase] (niepustej, po
  /// `searchableString`): id → jak pasuje ([SongSearchFields.match]).
  Future<Map<String, SongSearchMatch>> search(String searchablePhrase, {required Set<String> registeredEmails});

  /// Osoby dodające własne piosenki, w kolejności [headers]: id → osoby.
  /// Tylko piosenki, które je mają.
  Future<Map<String, List<ContributorRef>>> contributorRefs();

  Future<SongHeader> save(String id, String code) async =>
      (await saveAll({id: code})).single;

  Future<List<SongHeader>> saveAll(Map<String, String> codes);

  Future<bool> delete(String id);

}

/// Brak własnych piosenek (np. strona WWW).
class EmptyOwnSongsStore extends OwnSongsStore{

  EmptyOwnSongsStore();

  @override Future<void> open() async {}
  @override Future<void> close() async {}
  @override List<String> get errors => const [];
  @override List<SongHeader> get headers => const [];
  @override SongHeader? header(String id) => null;
  @override Future<String?> code(String id) async => null;
  @override Future<SongContent?> content(String id) async => null;
  @override Future<Map<String, String>> allCodes() async => const {};
  @override Future<Set<String>> idsWithText(String searchablePhrase) async => const {};
  @override Future<Map<String, SongSearchMatch>> search(String searchablePhrase, {required Set<String> registeredEmails}) async => const {};
  @override Future<Map<String, List<ContributorRef>>> contributorRefs() async => const {};
  @override Future<List<SongHeader>> saveAll(Map<String, String> codes) async => const [];
  @override Future<bool> delete(String id) async => false;

}
