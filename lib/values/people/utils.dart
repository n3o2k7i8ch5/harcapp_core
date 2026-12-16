import 'package:harcapp_core/comm_classes/text_utils.dart';
import 'package:harcapp_core/values/people/data.all.g.dart';
import 'package:harcapp_core/values/people/email.dart';
import 'package:harcapp_core/values/people/models.dart';

export 'package:harcapp_core/values/people/email.dart';

/// Klucz mapy to [normalizedEmail] — adresy w `data.dart` bywają pisane
/// wielką literą, a pytający mają adres z nagłówka mejla (zawsze małymi).
/// Bez tej normalizacji taki wpis nie dopasowałby się nigdy.
Map<String, RegisteredContributor> _buildAllRegisteredPeopleByEmailMap(){
  Map<String, RegisteredContributor> result = {};

  for(final entry in allRegisteredPeople)
    for(final email in entry.emails){
      final key = normalizedEmail(email);
      if(key.isEmpty) continue;
      result[key] = entry;
    }

  return result;
}

/// Osoba o tym adresie, bez względu na wielkość liter i otaczające spacje.
RegisteredContributor? registeredPersonByEmail(String? email) =>
    email == null? null: allRegisteredPeopleByEmailMap[normalizedEmail(email)];

final Map<String, RegisteredContributor> allRegisteredPeopleByEmailMap = _buildAllRegisteredPeopleByEmailMap();

/// Imię i nazwisko każdej zarejestrowanej osoby po [searchableWords], z jej
/// adresami ([normalizedEmail]).
final List<(String, List<String>)> _registeredSearchable = [
  for(final entry in allRegisteredPeople)
    (searchableWords(entry.person.name), [
      for(final email in entry.emails)
        if(normalizedEmail(email) case final e when e.isNotEmpty) e,
    ]),
];

/// Adresy zarejestrowanych osób, których imię i nazwisko pasuje do
/// [searchablePhrase] (już po [searchableWords]) jak w szukaniu piosenek
/// ([containsSearchPhrase]). Piosenka wskazuje taką
/// osobę samym adresem (`email_ref`), więc szukanie po osobie dodającej
/// porównuje adresy — imiona z rejestru nie siedzą w danych piosenki.
Set<String> registeredEmailsMatching(String searchablePhrase) => {
  for(final (name, emails) in _registeredSearchable)
    if(containsSearchPhrase(name, searchablePhrase)) ...emails,
};
