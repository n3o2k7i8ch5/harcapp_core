# Testy

Cel: szybkie, czytelne testy, z których każdy sprawdza coś, czego nie sprawdza inny. Czytaj przed dodaniem albo zmianą testu.

## Zasady

1. **Mały wzorzec zamiast śpiewnika.** Test zachowania buduje 1–3 piosenki z mapy w teście albo z fixture obok (`*_fixture.dart`), nie wczytuje całego śpiewnika.
2. **Cały śpiewnik raz.** Sprawdzenie „każda piosenka…” dopisz do istniejącego przebiegu po wszystkich plikach (`test/song_book/song_yaml_test.dart`), który czyta każdy plik raz i zbiera błędy do jednego `expect`. Nie dodawaj drugiej pętli po plikach i nie zastępuj całości próbką.
3. **Drogie rzeczy raz na plik.** Indeks, baza, wczytane dane: `setUpAll` albo `late final`, nie w każdym teście.
4. **Bez prawdziwego czasu.** Żadnego `Future.delayed`, `sleep`, timerów w `runAsync`. W widgetach czas to `tester.pump(Duration)`; poza nimi czekaj na konkretny `Future` albo `pumpEventQueue()`.
5. **Czas sprawdzaj dokładnie.** Gdy coś ma się stać po 400 ms, pompuj 400 ms i sprawdzaj. `pumpAndSettle` tylko dla stanu spoczynku, nigdy zamiast pomiaru czasu.
6. **Jeden widok na wiele przypadków.** Mały ekran testowy, jeden `pumpWidget` na kilka przypadków, gdy da się je pokazać naraz.
7. **Bez duplikatów.** Zanim dopiszesz test, poszukaj testu tej samej klasy i rozszerz go. Wspólne helpery trzymaj w jednym pliku obok testów, nie kopiuj ich.
8. **Błąd mówi, co się zepsuło.** `reason:` z id piosenki albo nazwą przypadku; przy zbiorczych sprawdzeniach lista błędów i `expect(errors, isEmpty)`.
9. **Nazwy i typy.** Nazwy testów po polsku i opisują zachowanie („× chowa pasek po 400 ms”); `group` na klasę albo funkcję; wszystko jawnie otypowane.
10. **Przyspieszanie nie osłabia.** Nie wolno przy tym usuwać asercji, zawężać danych ani zmniejszać dokładności czasu. Pokrycie (`flutter test --coverage`) nie może spaść.
11. **Wolne poza zwykłym przebiegiem.** Test, którego nie da się zejść poniżej ~1 s, najpierw przyspiesz; jeśli się nie da i nie jest potrzebny przy każdej zmianie: `@Tags(['slow'])` (pomija go `dart_test.yaml`; ręcznie `flutter test --run-skipped --tags slow`).

## Przed commitem

- `flutter test`: całość ma lecieć ok. 20 s; najwolniejsze są celowo `similarity/songbook_test.dart` i `song_search_test.dart`, bo działają na całym śpiewniku. Nowy plik testów: poniżej 1 s.
- Czasy plików: `flutter test --reporter json` (zdarzenia `testDone` mają czas).
