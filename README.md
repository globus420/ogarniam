# Ogarniam dorosłość

<img src="logo.png" width="96" alt="Logo">

Lista dnia, woda, opłaty, zakupy, cele, nałogi, treningi i rozwój osobisty połączone z grą 3D. Aplikacja na iPhone'a.

- `web/` to cała aplikacja (HTML, CSS, JavaScript, własny silnik WebGL 2)
- `App/` to natywna część iOS (Swift): zapis danych, powiadomienia, Kalendarz, Hevy, czynności dla Skrótów
- `build.sh` buduje niepodpisany plik `Ogarniam.ipa`, gotowy plik trafia do **Releases**

Dane użytkownika zostają tylko w telefonie i nie ma ich w tym repozytorium.

## Co jest gdzie (3.6)

- `web/js/app.js` ekrany i zasady gry, `quit.js` nałogi, `plan.js` cele, podsumowania, kalendarz, notatki i wydatki
- `web/js/mini.js` Kropek (zwierzak od wody) i wygląd Minimal. Ten sam rysunek dla widżetu jest w `Widgets/PetView.swift`, a wspólny stan w `Shared/WaterState.swift`
- `web/js/life.js` przypomnienia, ważne daty, woda, jedzenie, treningi, połączenia
- `web/js/gym.js` zapis treningu w aplikacji
- `web/js/food.js` wyszukiwarka produktów i skaner, `pics.js` rysunki jedzenia, `recipes.js` przepisy, `photos.js` autorzy zdjęć, `body.js` waga, wzrost, wiek i cel wody
- `web/js/products.js` produkty z polskich sklepów. To wyciąg z [Open Food Facts](https://world.openfoodfacts.org), udostępniony na tej samej licencji [ODbL 1.0](https://opendatacommons.org/licenses/odbl/1-0/). Tworzą go `tools/products.py` i `tools/products_sort.py`. Zdjęcia opakowań wczytują się z Open Food Facts (CC BY-SA 3.0)
- `web/img/p/` zdjęcia przepisów i podstawowych produktów z Wikimedia Commons (CC0, CC BY, CC BY-SA), przycięte i zmniejszone. Autorzy i licencje są w `photos.js` oraz w aplikacji. Wybiera je `tools/photos.py`
- `web/js/eat.js` zakładka Jedzenie: rozpoznawanie zdań typu „2 jajka i kromka chleba”, kalorie przepisów z linku, jadłospis i lodówka
- `web/js/extra.js` nastrój, pomysły na randkę, kalendarz cyklu i sprawdzanie, czy na telefonie jest najnowszy plik aplikacji (`NEW`)
- `web/js/magic.js` światy Jednorożce, Kwitnąca wiśnia i Kokardki
- `web/js/ai.js` rozmowa i plany, `link.js` przepisy z linku, tekstu i wyszukiwarki Ania Gotuje. Część natywna: `App/Assistant.swift`
- `ai-serwer/` pośrednik AI w Cloudflare Workers. Trzyma klucz OpenRouter autora, pilnuje dziennych limitów i używa jednego modelu (`MODEL` w `wrangler.jsonc`). Jego adres jest w `web/js/serwer.js`, a klucza nie ma nigdzie w repozytorium
- `web/js/season.js` sezon zimowy: daty, Winter Pass, New Year Reset, dźwięki
- `web/js/engine.js` silnik 3D, `world.js` światy, `models.js` i `winter.js` modele
- Zmiana w `web/` trafia do aplikacji sama. Zmiana w `App/`, `Shared/` lub `Widgets/` wymaga nowego pliku `.ipa`

## Dane

Dokumenty `items/*` i `days/*` mają ten sam format od wersji 1. Wersja 3.2 tylko dokłada pola i typy (`note`, `exp`, cele z krokami), a przed pierwszym uruchomieniem robi kopię, do której można wrócić w Ustawieniach, w zakładce Dane. Wersja 3.3 dokłada typy `bday` i `hevy` oraz pola dnia `wl`, `fd` i `fh`, a wersja 3.4 typy `live` i `foods` oraz pola dnia `bh`, `bl`, `au` i `kg` (waga). Wersja 3.5 dokłada tylko ustawienia (`pet`, `cl.bw`, wygląd `min`).

## Prywatność (3.6)

- Wydarzenia z Kalendarza są tylko wyświetlane. Nie trafiają do zapisu ani do kopii danych. Aplikacja zapisuje w Kalendarzu tylko własne wpisy, w osobnym kalendarzu „Ogarniam”
- Widżet i aplikacja mają wspólny schowek (App Group) z ilością wody, celem i imieniem Kropka. Podpis z tą grupą dodaje `build.sh`, a nową nazwę grupy nadaje SideStore
- Kod QR do AI zawiera osobny klucz z limitem. Drugi telefon zapisuje go dopiero po zgodzie
- Logowanie Hevy, klucz API oraz ID i sekret własnej aplikacji z portalu Hevy trzyma pęk kluczy iPhone'a. Aplikacja wysyła je tylko do `hevy.com` i `api.hevyapp.com`
- Waga, wzrost i wiek zostają w telefonie. Zdjęcia opakowań i wyszukiwanie w internecie łączą się z Open Food Facts
- Wiadomości do AI idą przez pośrednika autora aplikacji do OpenRouter. Pośrednik nie zapisuje treści, liczy tylko wiadomości po losowym numerze instalacji. Kto woli, łączy własne konto OpenRouter, a jego klucz trzyma pęk kluczy iPhone'a. Zapis rozmowy zostaje w telefonie i nie wchodzi do kopii danych. Zdjęcie posiłku jest zmniejszane w telefonie i wysyłane tylko po wybraniu go w aplikacji. Dzień użytkownika trafia do rozmowy tylko po włączeniu przełącznika
- Przepis z linku: aplikacja pobiera tylko stronę, której adres ktoś sam wkleił, bez ciasteczek i bez uruchamiania jej skryptów
- Kalorie z innych aplikacji przychodzą przez Skróty (czynność „Zapisz kalorie” albo adres `ogarniam://kcal?k=1840&b=120&w=200&t=60`)
