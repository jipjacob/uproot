<p align="center"><a href="../../README.md">English</a> · <a href="README.zh-Hans.md">简体中文</a> · <a href="README.zh-Hant.md">繁體中文</a> · <a href="README.ja.md">日本語</a> · <a href="README.ko.md">한국어</a> · <a href="README.de.md">Deutsch</a> · <a href="README.fr.md">Français</a> · <a href="README.es.md">Español</a> · <a href="README.pt-BR.md">Português (Brasil)</a> · <a href="README.it.md">Italiano</a> · <b>Nederlands</b> · <a href="README.pl.md">Polski</a> · <a href="README.ru.md">Русский</a> · <a href="README.tr.md">Türkçe</a></p>

<p align="center"><img src="../images/icon.png" alt="" width="128"></p>

<h1 align="center">Uproot</h1>

<p align="center">
  Een app-verwijderaar voor de Mac die de restanten meeneemt.<br>
  Native op Apple silicon, geschreven in Swift.<br>
  <a href="https://github.com/jipjacob/uproot/releases/latest"><b>Download Uproot</b></a> · macOS 26 of nieuwer
</p>

Een app naar de prullenmand slepen laat de instellingen, caches en achtergrondonderdelen op je schijf achter. Uproot verwijdert de app samen met alles wat ze heeft achtergelaten.

- Laat zien wat het heeft gevonden voordat er iets wordt verwijderd, en jij kiest wat weggaat
- Verplaatst dingen naar de prullenmand, verwijdert ze nooit definitief en helpt je ze terug te zetten
- Vindt restanten van apps die je lang geleden hebt verwijderd
- Optioneel grondig zoeken naar wat apps buiten de Bibliotheek neerzetten: opdrachtregel-tools, plug-ins, mappen met een punt
- Vertelt je wat het niet kan verwijderen, zoals een VPN-configuratie, en waar je dat kunt doen
- Verwijdert ook apps waarvoor een beheerderswachtwoord nodig is, via de Finder
- Gratis en open source, geen accounts, geen tracking, geen netwerktoegang
- In 14 talen: Engels, Chinees (vereenvoudigd en traditioneel), Japans, Koreaans, Duits, Frans, Spaans, Portugees (Brazilië), Italiaans, Nederlands, Pools, Russisch en Turks

Uproot is een native SwiftUI-app. Ze draait op Apple silicon en op Intel-Macs met macOS 26.

## Installeren

1. Download `Uproot-x.y.z.zip` van de [nieuwste release](https://github.com/jipjacob/uproot/releases/latest).
2. Pak het uit en sleep **Uproot** naar je map **Apps**.
3. Open Uproot. macOS meldt dat het de app niet kan controleren op malware. Klik op **Gereed**.
4. Open **Systeeminstellingen → Privacy en beveiliging**, scrol omlaag en klik op **Open toch** naast het bericht over Uproot. Bevestig met je wachtwoord of Touch ID.
5. Open Uproot opnieuw. De app vraagt om **Volledige schijftoegang** en toont de stappen. Je kunt **Niet nu** kiezen; Uproot werkt dan nog steeds, maar sommige restanten blijven achter.

Stap 3 en 4 zijn maar één keer nodig. macOS vraagt erom omdat Uproot gratis is en niet is ondertekend met een betaald Apple-ontwikkelaarscertificaat. Apple legt dit uit in [Een Mac-app van een onbekende ontwikkelaar openen](https://support.apple.com/guide/mac-help/open-a-mac-app-from-an-unknown-developer-mh40616/mac). Alle code staat hier als je wilt nagaan wat de app doet.

### Waarom Volledige schijftoegang

macOS beschermt delen van je Bibliotheek, zoals de gegevens die andere apps in hun sandbox-containers bewaren. Zonder Volledige schijftoegang weigert macOS elke app die te verplaatsen, dus ze zouden achterblijven. Uproot leest deze mappen alleen om bestanden te vinden die bij de gekozen app horen.

### Bijwerken

Download de nieuwe versie en sleep die naar Apps, ter vervanging van de oude. Je geschiedenis blijft bewaard. macOS vraagt mogelijk opnieuw om Volledige schijftoegang; sta die toe.

## Gebruik

**Apps** toont de apps op je Mac. Selecteer er een, of sleep een app uit de Finder naar het venster. Uproot toont de app en elk bijbehorend bestand dat het heeft gevonden, gegroepeerd per soort en met formaten. Haal het vinkje weg bij wat je wilt houden, of gebruik **Alles selecteren**, en klik op **Verplaats naar prullenmand**.

**Grondig zoeken** is een knop in de knoppenbalk en staat standaard uit. Als de knop aan staat, zoekt Uproot ook naar:

- verborgen mappen in je thuismap die de naam van de app dragen, zoals `~/.docker`, en mappen in `~/.config` en `/Users/Shared`
- plug-ins die de app heeft geïnstalleerd, zoals audio-plug-ins en voorkeurenpanelen
- opdrachtregel-tools in `/usr/local/bin` die verwijzen naar de app
- losse bestanden die het installatiepakket van de app in `/Library` of `/usr/local` heeft geplaatst, gelezen uit de eigen lijst van het installatieprogramma

Alles wat grondig zoeken toevoegt, is gemarkeerd met **Grondig zoeken** en niet voor je aangevinkt. Op deze plekken kunnen instellingen staan die je wilt houden, of bestanden die ook andere software gebruikt, dus jij kiest.

**Restanten** zoekt naar bestanden van apps die niet meer op je Mac staan. Hier is niets voor je aangevinkt. Bij elk onderdeel staat wanneer de bestanden voor het laatst zijn gewijzigd: een recente datum betekent dat iets ze nog gebruikt. Onderdelen van een ontwikkelaar die nog een andere app geïnstalleerd heeft, staan apart, omdat die app ze mogelijk nog gebruikt.

**Geschiedenis** verschijnt zodra je iets hebt verwijderd. Hier staat wat naar de prullenmand is gegaan, en met één klik zet je het terug, tot je de prullenmand leegmaakt. Onderdelen waarvoor een beheerderswachtwoord nodig was, zijn door de Finder verplaatst; zet die terug in de prullenmand zelf met **Zet terug** van de Finder. De geschiedenis geeft aan welke dat zijn.

De eerste keer dat een app een beheerderswachtwoord nodig heeft, vraagt macOS of Uproot de Finder mag bedienen. Uproot gebruikt de Finder om die onderdelen te verplaatsen, en de Finder vraagt om je wachtwoord.

## Hoe Uproot bepaalt wat het verwijdert

Een verwijderaar die gokt, kan de verkeerde bestanden verwijderen. Uproot volgt vaste regels:

- Het kijkt alleen in de mappen waar apps hun gegevens bewaren, zoals `~/Library/Caches`, `Preferences`, `Containers` en `Application Support`, en alleen naar de onderdelen die er direct in staan. Je documenten vallen er nooit onder.
- Een bestand hoort bij een app als het is genoemd naar de bundle-identifier van de app, of precies de naam draagt die je op de app ziet. Uproot zoekt niet op delen van namen.
- Apples eigen apps en alles wat `com.apple.*` heet, worden nooit verwijderd.
- Als een andere geïnstalleerde app eigenaar van een bestand kan zijn, blijft het staan, of wordt het niet aangevinkt getoond met de reden.
- Hulpprogramma’s die een app meelevert maar niet zelf heeft geschreven, zoals een meegeleverde Python of een updater, tellen niet mee: hun bestanden horen bij die software, waar die ook verder is geïnstalleerd.
- De app gaat eerst. Als macOS weigert haar te verplaatsen, blijven haar gegevens waar ze zijn.
- Er is geen code die definitief verwijdert. Alles gaat naar de prullenmand.

## Wat Uproot met rust laat

Uproot laat het je weten als het een van deze dingen ziet voor de app die je verwijdert, en opent de juiste plek voor je:

- VPN- en netwerkfilterconfiguraties die een app heeft toegevoegd. macOS bewaart die voor alle apps samen in één beschermd bestand, dus verwijder ze in Systeeminstellingen onder VPN.
- Hulpprogramma’s die een app bij het inloggen start. macOS toont die onder Algemeen › Inlogonderdelen en extensies.
- Achtergrondonderdelen die al draaien. Hun bestanden gaan naar de prullenmand, maar ze blijven draaien tot je uitlogt of opnieuw opstart.

En deze raakt of leest het nooit:

- Je sleutelhanger. Een app kan daar wachtwoorden of tokens hebben bewaard; zoek de naam op in Sleutelhangertoegang.
- Mappen tussen je eigen bestanden, zoals een map die een app in Documenten heeft gemaakt.
- Mappen die een installatieprogramma heeft gemaakt; grondig zoeken biedt de losse bestanden van het installatieprogramma aan, niet de mappen.

## Bouwen vanuit de broncode

Je hebt Xcode 26 of nieuwer nodig.

```sh
git clone https://github.com/jipjacob/uproot.git
cd uproot
open Uproot.xcodeproj
```

Kies het schema **Uproot** en voer het uit. Het projectbestand wordt gegenereerd uit `project.yml` met [XcodeGen](https://github.com/yonaskolb/XcodeGen); voer `xcodegen generate` uit nadat je het hebt aangepast.

De regels voor het vinden en verwijderen van bestanden staan in het pakket `UprootCore` en hebben hun eigen tests:

```sh
cd UprootCore
swift test                              # runs against a pretend Mac in a temporary folder
swift run uproot-scan --all             # read-only: what Uproot would offer to remove for each app
swift run uproot-scan --orphans         # read-only: the Leftovers list
```

Vertalingen staan in `Localization/`, één bestand per taal; `python3 scripts/make-strings.py` controleert ze en schrijft de stringcatalogi. `scripts/e2e.sh Uproot <folder>` voert de gebouwde app uit op een nagebootste Mac: het scant, verwijdert en herstelt één dummy-app. `scripts/release.sh <version>` bouwt de zip voor een release.

Het schema **Uproot Lite** is een variant in de sandbox, bewaard voor een mogelijke Mac App Store-uitgave. De sandbox verhindert dat het apps verplaatst die door een installatiepakket zijn geïnstalleerd, en de containers van andere apps, dus het wordt niet uitgebracht.

## Licentie

[MIT](../../LICENSE)
