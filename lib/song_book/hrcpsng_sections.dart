// Bez Fluttera: korzysta z tego też narzędzie (`tool/published_songs.dart`).

/// Sekcja pliku piosenek z oficjalnymi piosenkami śpiewnika.
const String kHrcpsngOfficialSection = 'official';

/// Sekcja pliku piosenek z ukrytymi piosenkami śpiewnika. Nazwa „conf” to
/// format pliku — zostaje, choć w kodzie te piosenki są ukryte (`hidden`).
const String kHrcpsngHiddenSection = 'conf';

/// Sekcje pliku piosenek.
const List<String> kHrcpsngSections = [kHrcpsngOfficialSection, kHrcpsngHiddenSection];
