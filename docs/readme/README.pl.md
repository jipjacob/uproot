<p align="center"><a href="../../README.md">English</a> · <a href="README.zh-Hans.md">简体中文</a> · <a href="README.zh-Hant.md">繁體中文</a> · <a href="README.ja.md">日本語</a> · <a href="README.ko.md">한국어</a> · <a href="README.de.md">Deutsch</a> · <a href="README.fr.md">Français</a> · <a href="README.es.md">Español</a> · <a href="README.pt-BR.md">Português (Brasil)</a> · <a href="README.it.md">Italiano</a> · <a href="README.nl.md">Nederlands</a> · <b>Polski</b> · <a href="README.ru.md">Русский</a> · <a href="README.tr.md">Türkçe</a></p>

<p align="center"><img src="../images/icon.png" alt="" width="128"></p>

<h1 align="center">Uproot</h1>

<p align="center">
  Program do odinstalowywania aplikacji na Maca, który usuwa także pozostałości.<br>
  Natywny na Apple silicon, napisany w Swift.<br>
  <a href="https://github.com/jipjacob/uproot/releases/latest"><b>Pobierz Uproot</b></a> · macOS 26 lub nowszy
</p>

Przeciągnięcie aplikacji do Kosza zostawia na dysku jej ustawienia, pamięć podręczną i rzeczy działające w tle. Uproot usuwa aplikację razem ze wszystkim, co po niej zostało.

- Pokazuje, co znalazł, zanim cokolwiek usunie, a Ty wybierasz, co ma zniknąć
- Przenosi rzeczy do Kosza, nigdy nie usuwa ich bezpowrotnie i pomaga je przywrócić
- Znajduje pozostałości po aplikacjach usuniętych dawno temu
- Opcjonalne dokładne wyszukiwanie tego, co aplikacje umieszczają poza folderem Biblioteki: narzędzi wiersza poleceń, wtyczek, folderów z kropką
- Mówi, czego nie może usunąć, na przykład konfiguracji VPN, i gdzie to zrobić
- Usuwa aplikacje wymagające hasła administratora za pośrednictwem Findera
- Darmowy i open source, bez kont, bez śledzenia, bez dostępu do sieci
- W 14 językach: angielski, chiński (uproszczony i tradycyjny), japoński, koreański, niemiecki, francuski, hiszpański, portugalski (Brazylia), włoski, niderlandzki, polski, rosyjski i turecki

Uproot to natywna aplikacja SwiftUI. Działa na Apple silicon oraz na Macach z procesorem Intel, na których jest macOS 26.

## Instalacja

1. Pobierz `Uproot-x.y.z.zip` z [najnowszego wydania](https://github.com/jipjacob/uproot/releases/latest).
2. Rozpakuj archiwum i przeciągnij **Uproot** do folderu **Aplikacje**.
3. Otwórz Uproot. macOS poinformuje, że nie może sprawdzić aplikacji pod kątem złośliwego oprogramowania. Kliknij **Gotowe**.
4. Otwórz **Ustawienia systemowe → Prywatność i ochrona**, przewiń w dół i kliknij **Otwórz mimo to** obok komunikatu o Uproot. Potwierdź hasłem lub Touch ID.
5. Otwórz Uproot ponownie. Poprosi o **Pełny dostęp do dysku** i pokaże, jak go przyznać. Możesz wybrać **Nie teraz**; Uproot nadal działa, ale niektóre pozostałości zostaną.

Kroki 3 i 4 są potrzebne tylko raz. macOS pyta, ponieważ Uproot jest darmowy i nie jest podpisany płatnym certyfikatem dewelopera Apple. Apple wyjaśnia to w artykule [Otwieranie aplikacji od nieznanego dewelopera na Macu](https://support.apple.com/guide/mac-help/open-a-mac-app-from-an-unknown-developer-mh40616/mac). Cały kod jest tutaj, jeśli chcesz sprawdzić, co robi.

### Dlaczego Pełny dostęp do dysku

macOS chroni części Twojego folderu Biblioteki, na przykład dane, które inne aplikacje przechowują w kontenerach piaskownicy. Bez pełnego dostępu do dysku macOS nie pozwala żadnej aplikacji ich przenosić, więc pozostałyby na miejscu. Uproot odczytuje te foldery wyłącznie po to, by znaleźć pliki należące do wybranej aplikacji.

### Aktualizacja

Pobierz nową wersję i przeciągnij ją do folderu Aplikacje, zastępując starą. Historia zostaje zachowana. macOS może ponownie poprosić o pełny dostęp do dysku; zezwól na niego.

## Użycie

Sekcja **Aplikacje** wyświetla aplikacje na Twoim Macu. Wybierz jedną lub przeciągnij aplikację z Findera do okna. Uproot pokaże aplikację i wszystkie znalezione powiązane pliki, pogrupowane według rodzaju, wraz z rozmiarami. Odznacz to, co chcesz zachować, lub użyj **Zaznacz wszystko**, a następnie kliknij **Przenieś do Kosza**.

**Dokładne wyszukiwanie** to przycisk na pasku narzędzi, domyślnie wyłączony. Gdy jest włączony, Uproot szuka dodatkowo:

- ukrytych folderów w folderze domowym, które noszą nazwę aplikacji, takich jak `~/.docker`, oraz folderów w `~/.config` i `/Users/Shared`
- wtyczek zainstalowanych przez aplikację, takich jak wtyczki audio i panele preferencji
- narzędzi wiersza poleceń w `/usr/local/bin`, które są dowiązaniami do aplikacji
- pojedynczych plików, które pakiet instalacyjny aplikacji umieścił w `/Library` lub `/usr/local`, odczytanych z listy samego instalatora

Wszystko, co dodaje dokładne wyszukiwanie, jest oznaczone jako **Dokładne wyszukiwanie** i nie jest zaznaczone z góry. W tych miejscach mogą być ustawienia, które chcesz zachować, lub pliki używane także przez inne oprogramowanie, więc to Ty wybierasz.

**Pozostałości** szukają plików aplikacji, których nie ma już na Twoim Macu. Nic nie jest tu zaznaczone z góry. Każdy wpis pokazuje, kiedy jego pliki ostatnio się zmieniły: niedawna data oznacza, że coś nadal z nich korzysta. Wpisy dewelopera, który ma nadal zainstalowaną inną aplikację, są wymienione osobno, ponieważ ta aplikacja może ich jeszcze używać.

**Historia** pojawia się po usunięciu czegokolwiek. Wymienia to, co trafiło do Kosza, i jednym kliknięciem to przywraca, dopóki nie opróżnisz Kosza. Rzeczy, które wymagały hasła administratora, przeniósł Finder; przywróć je w samym Koszu za pomocą polecenia Findera **Przywróć z Kosza**. Historia oznacza, które to rzeczy.

Gdy aplikacja po raz pierwszy wymaga hasła administratora, macOS pyta, czy Uproot może sterować Finderem. Uproot używa Findera do przeniesienia tych rzeczy, a Finder prosi o Twoje hasło.

## Jak Uproot decyduje, co usunąć

Program do odinstalowywania, który zgaduje, może usunąć niewłaściwe pliki. Uproot trzyma się stałych zasad:

- Szuka tylko w folderach, w których aplikacje przechowują dane, takich jak `~/Library/Caches`, `Preferences`, `Containers` i `Application Support`, i tylko wśród rzeczy leżących bezpośrednio w nich. Twoje dokumenty nigdy nie są brane pod uwagę.
- Plik należy do aplikacji, gdy nosi nazwę identyfikatora pakietu aplikacji lub dokładną nazwę, którą widzisz przy aplikacji. Uproot nie dopasowuje fragmentów nazw.
- Aplikacje Apple i wszystko, co nazywa się `com.apple.*`, nigdy nie są usuwane.
- Gdy plik mógłby należeć do innej zainstalowanej aplikacji, zostaje albo jest pokazany bez zaznaczenia wraz z powodem.
- Programy pomocnicze, które aplikacja zawiera, ale ich nie napisała, takie jak wbudowany Python lub program aktualizujący, nie są brane pod uwagę: ich pliki należą do tego oprogramowania, gdziekolwiek jeszcze jest zainstalowane.
- Najpierw trafia aplikacja. Jeśli macOS odmówi jej przeniesienia, jej dane zostają tam, gdzie są.
- W kodzie nie ma niczego, co usuwałoby bezpowrotnie. Wszystko trafia do Kosza.

## Czego Uproot nie rusza

Uproot informuje, gdy zobaczy coś takiego przy usuwanej aplikacji, i otwiera właściwe miejsce:

- Konfiguracje VPN i filtrów sieciowych dodane przez aplikację. macOS przechowuje je dla wszystkich aplikacji razem w jednym chronionym pliku, więc usuń je w Ustawieniach systemowych w sekcji VPN.
- Programy pomocnicze uruchamiane przez aplikację podczas logowania. macOS wymienia je w sekcji Ogólne › Rzeczy i rozszerzenia otwierane podczas logowania.
- Rzeczy w tle, które już działają. Ich pliki trafiają do Kosza, ale działają dalej do czasu wylogowania lub ponownego uruchomienia.

Tych rzeczy nigdy nie dotyka ani nie odczytuje:

- Twojego pęku kluczy. Aplikacja mogła zapisać tam hasła lub tokeny; poszukaj jej nazwy w aplikacji Dostęp do pęku kluczy.
- Folderów wśród Twoich własnych plików, takich jak folder utworzony przez aplikację w Dokumentach.
- Folderów utworzonych przez instalator; dokładne wyszukiwanie oferuje pojedyncze pliki instalatora, a nie jego foldery.

## Budowanie ze źródeł

Potrzebujesz Xcode 26 lub nowszego.

```sh
git clone https://github.com/jipjacob/uproot.git
cd uproot
open Uproot.xcodeproj
```

Wybierz schemat **Uproot** i uruchom. Plik projektu jest generowany z `project.yml` za pomocą [XcodeGen](https://github.com/yonaskolb/XcodeGen); po jego zmianie uruchom `xcodegen generate`.

Zasady wyszukiwania i usuwania plików znajdują się w pakiecie `UprootCore` i mają własne testy:

```sh
cd UprootCore
swift test                              # runs against a pretend Mac in a temporary folder
swift run uproot-scan --all             # read-only: what Uproot would offer to remove for each app
swift run uproot-scan --orphans         # read-only: the Leftovers list
```

Tłumaczenia znajdują się w `Localization/`, po jednym pliku na język; `python3 scripts/make-strings.py` sprawdza je i zapisuje katalogi ciągów. `scripts/e2e.sh Uproot <folder>` uruchamia zbudowaną aplikację na udawanym Macu: skanuje, usuwa i przywraca jedną atrapę aplikacji. `scripts/release.sh <version>` buduje archiwum zip do wydania.

Schemat **Uproot Lite** to wariant w piaskownicy, zachowany na potrzeby możliwego wydania w Mac App Store. Piaskownica uniemożliwia mu przenoszenie aplikacji zainstalowanych przez pakiet instalacyjny oraz kontenerów innych aplikacji, więc nie jest wydawany.

## Licencja

[MIT](../../LICENSE)
