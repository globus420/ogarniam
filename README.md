# Ogarniam dorosłość

<img src="logo.png" width="96" alt="Logo">

Lista dnia, woda, opłaty, zakupy, cele, nałogi, treningi i glow up połączone z grą 3D. Aplikacja na iPhone'a.

- `web/` to cała aplikacja (HTML, CSS, JavaScript, własny silnik WebGL 2)
- `App/` to natywna część iOS (Swift): zapis danych, powiadomienia, Kalendarz, Hevy, czynności dla Skrótów
- `build.sh` buduje niepodpisany plik `Ogarniam.ipa`, gotowy plik trafia do **Releases**

Dane użytkownika zostają tylko w telefonie i nie ma ich w tym repozytorium.

## Co jest gdzie (3.3)

- `web/js/app.js` ekrany i zasady gry, `quit.js` nałogi, `plan.js` cele, podsumowania, kalendarz, notatki i wydatki
- `web/js/life.js` przypomnienia, ważne daty, woda, jedzenie, treningi, połączenia
- `web/js/season.js` sezon zimowy: daty, Winter Pass, New Year Reset, dźwięki
- `web/js/engine.js` silnik 3D, `world.js` światy, `models.js` i `winter.js` modele
- Zmiana w `web/` trafia do aplikacji sama. Zmiana w `App/`, `Shared/` lub `Widgets/` wymaga nowego pliku `.ipa`

## Dane

Dokumenty `items/*` i `days/*` mają ten sam format od wersji 1. Wersja 3.2 tylko dokłada pola i typy (`note`, `exp`, cele z krokami), a przed pierwszym uruchomieniem robi kopię, do której można wrócić w Ustawieniach, w zakładce Dane. Wersja 3.3 dokłada typy `bday` i `hevy` oraz pola dnia `wl`, `fd` i `fh`.

## Prywatność (3.3)

- Wydarzenia z Kalendarza są tylko wyświetlane. Nie trafiają do zapisu ani do kopii danych
- Klucz Hevy trzyma pęk kluczy iPhone'a. Aplikacja łączy się z nim tylko z `api.hevyapp.com`
- Kalorie z innych aplikacji przychodzą przez Skróty (czynność „Zapisz kalorie” albo adres `ogarniam://kcal?k=1840&b=120&w=200&t=60`)
