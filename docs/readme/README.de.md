<p align="center"><a href="../../README.md">English</a> · <a href="README.zh-Hans.md">简体中文</a> · <a href="README.zh-Hant.md">繁體中文</a> · <a href="README.ja.md">日本語</a> · <a href="README.ko.md">한국어</a> · <b>Deutsch</b> · <a href="README.fr.md">Français</a> · <a href="README.es.md">Español</a> · <a href="README.pt-BR.md">Português (Brasil)</a> · <a href="README.it.md">Italiano</a> · <a href="README.nl.md">Nederlands</a> · <a href="README.pl.md">Polski</a> · <a href="README.ru.md">Русский</a> · <a href="README.tr.md">Türkçe</a></p>

<p align="center"><img src="../images/icon.png" alt="" width="128"></p>

<h1 align="center">Uproot</h1>

<p align="center">
  Ein App-Deinstallierer für den Mac, der die Überreste gleich mitnimmt.<br>
  Nativ auf Apple Silicon, geschrieben in Swift.<br>
  <a href="https://github.com/jipjacob/uproot/releases/latest"><b>Uproot laden</b></a> · macOS 26 oder neuer
</p>

Wenn du eine App in den Papierkorb ziehst, bleiben ihre Einstellungen, Caches und Hintergrundobjekte auf deiner Festplatte zurück. Uproot entfernt die App zusammen mit allem, was sie hinterlassen hat.

- Zeigt, was es gefunden hat, bevor etwas entfernt wird, und du entscheidest, was verschwindet
- Legt Dinge in den Papierkorb, löscht sie nie endgültig und hilft dir, sie zurückzulegen
- Findet Überreste von Apps, die du schon vor langer Zeit entfernt hast
- Optionale gründliche Suche nach dem, was Apps außerhalb der Library ablegen: Befehlszeilenprogramme, Plug-ins, Punkt-Ordner
- Sagt dir, was es nicht entfernen kann, etwa eine VPN-Konfiguration, und wo du das tun kannst
- Entfernt über den Finder auch Apps, für die ein Administratorpasswort nötig ist
- Kostenlos und Open Source, ohne Konto, ohne Tracking, ohne Netzwerkzugriff
- In 14 Sprachen: Englisch, Chinesisch (vereinfacht und traditionell), Japanisch, Koreanisch, Deutsch, Französisch, Spanisch, Portugiesisch (Brasilien), Italienisch, Niederländisch, Polnisch, Russisch und Türkisch

Uproot ist eine native SwiftUI-App. Sie läuft auf Apple Silicon und auf Intel-Macs mit macOS 26.

## Installation

1. Lade `Uproot-x.y.z.zip` von der [neuesten Version](https://github.com/jipjacob/uproot/releases/latest) herunter.
2. Entpacke die Datei und ziehe **Uproot** in deinen Ordner **Programme**.
3. Öffne Uproot. macOS meldet, dass es die App nicht auf Schadsoftware prüfen kann. Klicke auf **Fertig**.
4. Öffne **Systemeinstellungen → Datenschutz & Sicherheit**, scrolle nach unten und klicke bei der Uproot-Meldung auf **Dennoch öffnen**. Bestätige mit deinem Passwort oder Touch ID.
5. Öffne Uproot erneut. Die App bittet um den **Festplattenvollzugriff** und zeigt dir die Schritte. Du kannst **Später** wählen; Uproot funktioniert dann weiterhin, aber einige Überreste bleiben zurück.

Schritt 3 und 4 sind nur einmal nötig. macOS fragt nach, weil Uproot kostenlos ist und nicht mit einem kostenpflichtigen Apple-Entwicklerzertifikat signiert wurde. Apple erklärt das unter [Mac-App von einem unbekannten Entwickler öffnen](https://support.apple.com/guide/mac-help/open-a-mac-app-from-an-unknown-developer-mh40616/mac). Der gesamte Code liegt hier, falls du prüfen möchtest, was die App tut.

### Warum der Festplattenvollzugriff

macOS schützt Teile deiner Library, etwa die Daten, die andere Apps in ihren Sandbox-Containern ablegen. Ohne Festplattenvollzugriff erlaubt macOS keiner App, diese zu bewegen, sie würden also zurückbleiben. Uproot liest diese Ordner nur, um Dateien zu finden, die zur gewählten App gehören.

### Aktualisieren

Lade die neue Version herunter und ziehe sie in den Ordner „Programme“, sodass sie die alte ersetzt. Dein Verlauf bleibt erhalten. Möglicherweise fragt macOS erneut nach dem Festplattenvollzugriff; erlaube ihn.

## Verwendung

**Apps** listet die Apps auf deinem Mac auf. Wähle eine aus oder ziehe eine App aus dem Finder in das Fenster. Uproot zeigt die App und jede zugehörige Datei, die es gefunden hat, nach Art gruppiert und mit Größen. Entferne das Häkchen bei dem, was du behalten möchtest, oder nutze **Alles auswählen**, und klicke auf **In den Papierkorb legen**.

**Gründliche Suche** ist eine Schaltfläche in der Symbolleiste und standardmäßig ausgeschaltet. Ist sie aktiv, sucht Uproot zusätzlich nach:

- versteckten Ordnern in deinem Home-Ordner, die den Namen der App tragen, etwa `~/.docker`, sowie Ordnern in `~/.config` und `/Users/Shared`
- Plug-ins, die die App installiert hat, etwa Audio-Plug-ins und Systemeinstellungs-Bereiche
- Befehlszeilenprogrammen in `/usr/local/bin`, die Verknüpfungen in die App sind
- einzelnen Dateien, die das Installationspaket der App in `/Library` oder `/usr/local` abgelegt hat, gelesen aus der eigenen Liste des Installers

Alles, was eine gründliche Suche hinzufügt, ist mit **Gründliche Suche** markiert und nicht für dich angehakt. An diesen Orten können Einstellungen liegen, die du behalten möchtest, oder Dateien, die auch andere Software nutzt, deshalb entscheidest du.

**Überreste** sucht nach Dateien von Apps, die nicht mehr auf deinem Mac sind. Hier ist nichts für dich angehakt. Jeder Eintrag zeigt, wann seine Dateien zuletzt geändert wurden: Ein aktuelles Datum bedeutet, dass etwas sie noch verwendet. Einträge eines Entwicklers, von dem noch eine andere App installiert ist, werden getrennt aufgelistet, weil diese App sie möglicherweise noch nutzt.

**Verlauf** erscheint, sobald du etwas entfernt hast. Er listet auf, was in den Papierkorb gelegt wurde, und legt es mit einem Klick zurück, bis du den Papierkorb entleerst. Objekte, für die ein Administratorpasswort nötig war, hat der Finder bewegt; lege diese im Papierkorb selbst mit der Funktion **Zurücklegen** des Finders zurück. Der Verlauf kennzeichnet, um welche es sich handelt.

Wenn eine App zum ersten Mal ein Administratorpasswort braucht, fragt macOS, ob Uproot den Finder steuern darf. Uproot nutzt den Finder, um diese Objekte zu bewegen, und der Finder fragt nach deinem Passwort.

## Wie Uproot entscheidet, was entfernt wird

Ein Deinstallierer, der rät, kann die falschen Dateien entfernen. Uproot folgt festen Regeln:

- Es sucht nur in den Ordnern, in denen Apps ihre Daten ablegen, etwa `~/Library/Caches`, `Preferences`, `Containers` und `Application Support`, und nur bei den Objekten direkt darin. Deine Dokumente sind nie betroffen.
- Eine Datei gehört zu einer App, wenn sie nach der Bundle-Kennung der App benannt ist oder genau den Namen trägt, den du an der App siehst. Uproot gleicht keine Namensteile ab.
- Apples eigene Apps und alles, was `com.apple.*` heißt, werden nie entfernt.
- Wenn eine andere installierte App eine Datei besitzen könnte, bleibt sie erhalten oder wird mit dem Grund nicht angehakt angezeigt.
- Hilfsprogramme, die eine App mitbringt, aber nicht selbst geschrieben hat, etwa ein mitgeliefertes Python oder ein Updater, zählen nicht: Ihre Dateien gehören zu dieser Software, wo auch immer sie sonst installiert ist.
- Die App kommt zuerst. Wenn macOS sich weigert, sie zu bewegen, bleiben ihre Daten, wo sie sind.
- Es gibt keinen Code, der endgültig löscht. Alles kommt in den Papierkorb.

## Was Uproot in Ruhe lässt

Uproot sagt dir Bescheid, wenn es eines davon für die App sieht, die du entfernst, und öffnet den passenden Ort für dich:

- VPN- und Netzwerkfilterkonfigurationen, die eine App hinzugefügt hat. macOS bewahrt sie für alle Apps gemeinsam in einer geschützten Datei auf, entferne sie also in den Systemeinstellungen unter „VPN“.
- Hilfsprogramme, die eine App bei der Anmeldung startet. macOS listet sie unter „Allgemein“ › „Anmeldeobjekte & Erweiterungen“ auf.
- Hintergrundobjekte, die bereits laufen. Ihre Dateien kommen in den Papierkorb, aber sie laufen weiter, bis du dich abmeldest oder neu startest.

Und diese berührt oder liest es nie:

- Deinen Schlüsselbund. Eine App kann dort Passwörter oder Tokens abgelegt haben; suche in der Schlüsselbundverwaltung nach ihrem Namen.
- Ordner zwischen deinen eigenen Dateien, etwa einen Ordner, den eine App in „Dokumente“ angelegt hat.
- Ordner, die ein Installer angelegt hat; eine gründliche Suche bietet die einzelnen Dateien des Installers an, nicht seine Ordner.

## Aus dem Quellcode bauen

Du brauchst Xcode 26 oder neuer.

```sh
git clone https://github.com/jipjacob/uproot.git
cd uproot
open Uproot.xcodeproj
```

Wähle das Schema **Uproot** und starte es. Die Projektdatei wird mit [XcodeGen](https://github.com/yonaskolb/XcodeGen) aus `project.yml` erzeugt; führe nach einer Änderung `xcodegen generate` aus.

Die Regeln zum Finden und Entfernen von Dateien liegen im Paket `UprootCore` und haben eigene Tests:

```sh
cd UprootCore
swift test                              # runs against a pretend Mac in a temporary folder
swift run uproot-scan --all             # read-only: what Uproot would offer to remove for each app
swift run uproot-scan --orphans         # read-only: the Leftovers list
```

Übersetzungen liegen in `Localization/`, eine Datei pro Sprache; `python3 scripts/make-strings.py` prüft sie und schreibt die String-Kataloge. `scripts/e2e.sh Uproot <folder>` führt die gebaute App gegen einen simulierten Mac aus: Es durchsucht, entfernt und stellt eine Dummy-App wieder her. `scripts/release.sh <version>` baut die ZIP-Datei für eine Version.

Das Schema **Uproot Lite** ist eine Sandbox-Variante, die für eine mögliche Mac-App-Store-Ausgabe aufbewahrt wird. Die Sandbox hindert sie daran, per Installationspaket installierte Apps und die Container anderer Apps zu bewegen, daher wird sie nicht veröffentlicht.

## Lizenz

[MIT](../../LICENSE)
