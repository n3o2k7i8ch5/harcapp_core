import 'package:harcapp_core/comm_classes/meto.dart';
import 'package:harcapp_core/harcthought/konspekts/data/level_examples.dart';
import 'package:harcapp_core/values/people/data.dart';

import '../../konspekt.dart';

Konspekt cichy_przyjaciel = Konspekt(
    name: 'cichy_przyjaciel',
    title: 'Cichy przyjaciel',
    additionalSearchPhrases: ['tajny przyjaciel', 'tajemniczy przyjaciel', 'tajny mikołaj', 'dobre uczynki'],
    category: KonspektCategory.harcerskie,
    type: KonspektType.zwyczaj,
    spheres: {
      KonspektSphere.duch: KonspektSphereDetails(
          levels: {
            KonspektSphereLevel.duchPostawy: KonspektSphereFields(
                fields: {
                  postawaMyslenieOInnych: {
                    KonspektSphereFactor.duchBezposrednieDoswiadczenie,
                    KonspektSphereFactor.duchWspolnota_WzajemnoscOddzialywan,
                  },
                  postawaWdziecznosc: {
                    KonspektSphereFactor.duchBezposrednieDoswiadczenie,
                    KonspektSphereFactor.duchWspolnota_WzajemnoscOddzialywan,
                  },
                }
            ),
          }
      ),
      KonspektSphere.relacje: KonspektSphereDetails(
          levels: {
            KonspektSphereLevel.other: KonspektSphereFields(
                fields: {
                  relBudowanieRelacjiZaufania: null,
                  relBudowanieWspolnotyPrzezIntensywneDoswiadczenia: null,
                }
            )
          }
      )
    },
    metos: [Meto.harc, Meto.hs, Meto.wedro],
    coverAuthor: 'Freepik (freepik)',
    authors: [KonspektAuthor(DANIEL_IWANICKI.toContributorRef())],
    customDuration: Duration(days: 7),
    aims: [
      'Kształtowanie u uczestników postawy myślenia o innych',
      'Kształtowanie u uczestników postawy wdzięczności',
      'Kształtowanie u uczestników wartości dobra czynionego bez rozgłosu',
    ],
    materials: [
      KonspektMaterial(
        amount: 1, amountUnit: KonspektMaterialAmountUnit.perAttendant,
        name: 'Karteczka z imieniem uczestnika do losowania',
        additionalPreparation: 'Przygotować karteczki z imionami wszystkich uczestników.',
      ),
      KonspektMaterial(
        amount: 1,
        name: 'Pojemnik na karteczki (np. kapelusz)',
      ),
    ],
    summary: 'Uczestnicy na początku wyjazdu losują po jednej osobie z grupy i przez cały wyjazd po cichu, bez zdradzania się, robią dla niej drobne, miłe rzeczy. Na zakończenie wszyscy odkrywają, kto był czyim cichym przyjacielem.',
    description: '<p style="text-align:justify;">Forma trwa przez cały wyjazd (np. tygodniowy obóz). Na jego początku prowadzący tłumaczy zasady, a każdy uczestnik po cichu losuje karteczkę z imieniem jednej osoby z grupy i nikomu jej nie pokazuje. Prowadzący pilnuje, by nikt nie wylosował samego siebie. Przez kolejne dni uczestnik po cichu robi dla wylosowanej osoby drobne, miłe rzeczy, nie zdradzając się. Ostatniego dnia wszyscy odkrywają, kto był czyim cichym przyjacielem.'
        '<br>'
        '<br>Prowadzący powinien podkreślić, że dobro ma być czynione <b>po cichu</b> i <b>bez oczekiwania na podziękowania</b>.'
        '<br>'
        '<br><b>Zasady:</b></p>'
        '<ul>'
        '<li><p style="text-align:justify;">uczestnik nie może się zdradzać; jeśli zostanie wykryty, wylosowana osoba nie ujawnia tego głośno,</p></li>'
        '<li><p style="text-align:justify;">uczestnik nie robi nic kosztownego ani złośliwego,</p></li>'
        '<li><p style="text-align:justify;">każdy uczestnik, który jest cichym przyjacielem, jest też obdarowywany przez swojego cichego przyjaciela.</p></li>'
        '</ul>'
        '<p style="text-align:justify;"><b>Przykładowe rzeczy do zrobienia</b> (dla inspiracji prowadzący może przedstawić je uczestnikom):</p>'
        '<ul>'
        '<li><p style="text-align:justify;">miły liścik, rysunek albo dobre słowo na karteczce w śpiworze, bucie lub plecaku,</p></li>'
        '<li><p style="text-align:justify;">pomoc w dyżurze (np. przy zmywaniu, noszeniu wody, sprzątaniu) tak, by wylosowana osoba tego nie zauważyła,</p></li>'
        '<li><p style="text-align:justify;">drobny prezent z tego, co jest pod ręką (bransoletka, figurka, wianek z kwiatów),</p></li>'
        '<li><p style="text-align:justify;">pościelenie pryczy, złożenie rzeczy,</p></li>'
        '<li><p style="text-align:justify;">powieszenie mokrego prania,</p></li>'
        '<li><p style="text-align:justify;">zadbanie o miejsce przy ognisku, przy stole,</p></li>'
        '<li><p style="text-align:justify;">zrobienie herbaty podczas postoju na wędrówce,</p></li>'
        '<li><p style="text-align:justify;">poproszenie przy ognisku o piosenkę „od przyjaciela”,</p></li>'
        '<li><p style="text-align:justify;">zatroszczenie się o to, czy wszystko gra, jeśli wylosowana osoba stoi z boku.</p></li>'
        '</ul>'
        '<p style="text-align:justify;"><b>Codzienne podsumowanie</b> (opcjonalnie). Wieczorem, np. w kręgu, prowadzący zadaje kilka pytań, nie dopytując o szczegóły i nie zdradzając, kto kogo wylosował:</p>'
        '<ul>'
        '<li><p style="text-align:justify;">Czy ktoś dziś zauważył coś miłego, co ktoś dla niego zrobił?</p></li>'
        '<li><p style="text-align:justify;">Jak się czujesz w roli cichego przyjaciela?</p></li>'
        '<li><p style="text-align:justify;">Co jutro można zrobić lepiej?</p></li>'
        '</ul>'
        '<p style="text-align:justify;"><b>Finał.</b> Ostatniego dnia, np. przy ognisku, uczestnicy po kolei odgadują, kto był ich cichym przyjacielem, a następnie wszyscy się ujawniają. Każdy może opowiedzieć, co zrobił i co sam otrzymał.'
        '<br>'
        '<br>Na zakończenie prowadzący prowadzi rozmowę: jak to jest dawać dobro anonimowo, a jak je otrzymywać? Co z tej formy warto zabrać do codzienności w drużynie?</p>',
    howToFail: [
      'Pozwolić, by forma zamarła po pierwszych dniach, bo nikt o niej nie przypomina',
      'Dopuścić do żartów kosztem wylosowanej osoby lub do ujawniania, kto kogo wylosował',
      'Nie dopilnować, by nikt nie został pominięty',
    ]
);
