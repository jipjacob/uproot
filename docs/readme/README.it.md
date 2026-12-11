<p align="center"><a href="../../README.md">English</a> · <a href="README.zh-Hans.md">简体中文</a> · <a href="README.zh-Hant.md">繁體中文</a> · <a href="README.ja.md">日本語</a> · <a href="README.ko.md">한국어</a> · <a href="README.de.md">Deutsch</a> · <a href="README.fr.md">Français</a> · <a href="README.es.md">Español</a> · <a href="README.pt-BR.md">Português (Brasil)</a> · <b>Italiano</b> · <a href="README.nl.md">Nederlands</a> · <a href="README.pl.md">Polski</a> · <a href="README.ru.md">Русский</a> · <a href="README.tr.md">Türkçe</a></p>

<p align="center"><img src="../images/icon.png" alt="" width="128"></p>

<h1 align="center">Uproot</h1>

<p align="center">
  Un programma per disinstallare le app su Mac che si porta via anche i residui.<br>
  Nativo su Apple silicon, scritto in Swift.<br>
  <a href="https://github.com/jipjacob/uproot/releases/latest"><b>Scarica Uproot</b></a> · macOS 26 o versioni successive
</p>

Trascinare un'app nel Cestino lascia sul disco le sue impostazioni, le cache e gli elementi in background. Uproot rimuove l'app insieme a tutto ciò che ha lasciato.

- Mostra ciò che ha trovato prima di rimuovere qualsiasi cosa, e scegli tu cosa va via
- Sposta gli elementi nel Cestino, non li elimina mai definitivamente e ti aiuta a ripristinarli
- Trova i residui di app rimosse molto tempo fa
- Ricerca approfondita facoltativa di ciò che le app mettono fuori dalla Libreria: strumenti da riga di comando, plugin, cartelle con il punto
- Ti dice cosa non può rimuovere, come una configurazione VPN, e dove farlo
- Rimuove tramite il Finder anche le app che richiedono la password di un amministratore
- Gratuito e open source, senza account, senza tracciamento, senza accesso alla rete
- In 14 lingue: inglese, cinese (semplificato e tradizionale), giapponese, coreano, tedesco, francese, spagnolo, portoghese (Brasile), italiano, olandese, polacco, russo e turco

Uproot è un'app SwiftUI nativa. Funziona su Apple silicon e sui Mac Intel con macOS 26.

## Installazione

1. Scarica `Uproot-x.y.z.zip` dall'[ultima versione](https://github.com/jipjacob/uproot/releases/latest).
2. Decomprimilo e trascina **Uproot** nella cartella **Applicazioni**.
3. Apri Uproot. macOS dice che non può verificare l'assenza di software dannoso nell'app. Fai clic su **Fine**.
4. Apri **Impostazioni di Sistema → Privacy e sicurezza**, scorri verso il basso e fai clic su **Apri comunque** accanto al messaggio su Uproot. Conferma con la password o con Touch ID.
5. Riapri Uproot. L'app richiede l'**accesso completo al disco** e mostra i passaggi. Puoi scegliere **Non ora**; Uproot funziona comunque, ma alcuni residui restano.

I passaggi 3 e 4 servono solo una volta. macOS lo chiede perché Uproot è gratuito e non è firmato con un certificato sviluppatore Apple a pagamento. Apple lo spiega in [Aprire un’app Mac di uno sviluppatore non identificato](https://support.apple.com/guide/mac-help/open-a-mac-app-from-an-unknown-developer-mh40616/mac). Tutto il codice è qui, se vuoi verificare cosa fa.

### Perché l'accesso completo al disco

macOS protegge parti della tua Libreria, come i dati che le altre app conservano nei loro contenitori sandbox. Senza l'accesso completo al disco macOS non permette ad alcuna app di spostarli, quindi resterebbero lì. Uproot legge queste cartelle solo per trovare i file che appartengono all'app che hai scelto.

### Aggiornamento

Scarica la nuova versione e trascinala in Applicazioni, sostituendo quella vecchia. La tua cronologia viene conservata. macOS potrebbe chiedere di nuovo l'accesso completo al disco; consentilo.

## Uso

**App** elenca le app presenti sul tuo Mac. Selezionane una, oppure trascina un'app dal Finder nella finestra. Uproot mostra l'app e ogni file correlato che ha trovato, raggruppati per tipo, con le dimensioni. Togli la spunta a ciò che vuoi tenere, oppure usa **Seleziona tutto**, e fai clic su **Sposta nel Cestino**.

**Ricerca approfondita** è un pulsante nella barra degli strumenti, disattivato per impostazione predefinita. Quando è attiva, Uproot cerca anche:

- cartelle nascoste nella tua cartella Home che portano il nome dell'app, come `~/.docker`, e cartelle in `~/.config` e `/Users/Shared`
- plugin installati dall'app, come i plugin audio e i pannelli delle preferenze
- strumenti da riga di comando in `/usr/local/bin` che sono collegamenti all'app
- singoli file che il pacchetto di installazione dell'app ha messo in `/Library` o `/usr/local`, letti dall'elenco dell'installatore stesso

Tutto ciò che una ricerca approfondita aggiunge è contrassegnato come **Ricerca approfondita** e non è spuntato per te. Questi percorsi possono contenere impostazioni che vuoi tenere, o file usati anche da altro software, quindi scegli tu.

**Residui** cerca i file delle app che non sono più sul tuo Mac. Qui nulla è spuntato per te. Ogni voce mostra quando i suoi file sono stati modificati l'ultima volta: una data recente significa che qualcosa li usa ancora. Le voci di uno sviluppatore che ha ancora un'altra app installata sono elencate a parte, perché quell'app potrebbe ancora usarle.

**Cronologia** compare dopo che hai rimosso qualcosa. Elenca ciò che è finito nel Cestino e lo ripristina con un clic, finché non svuoti il Cestino. Gli elementi che richiedevano la password di un amministratore sono stati spostati dal Finder; ripristinali direttamente dal Cestino con il comando **Ripristina** del Finder. La cronologia indica quali sono.

La prima volta che un'app richiede la password di un amministratore, macOS chiede se Uproot può controllare il Finder. Uproot usa il Finder per spostare quegli elementi, e il Finder chiede la tua password.

## Come Uproot decide cosa rimuovere

Un programma di disinstallazione che tira a indovinare può rimuovere i file sbagliati. Uproot segue regole fisse:

- Cerca solo nelle cartelle in cui le app conservano i propri dati, come `~/Library/Caches`, `Preferences`, `Containers` e `Application Support`, e solo tra gli elementi direttamente al loro interno. I tuoi documenti non sono mai coinvolti.
- Un file appartiene a un'app quando ha il nome dell'identificatore bundle dell'app, oppure il nome esatto che vedi sull'app. Uproot non fa corrispondenze su parti di nomi.
- Le app di Apple e tutto ciò che si chiama `com.apple.*` non vengono mai rimossi.
- Quando un'altra app installata potrebbe essere proprietaria di un file, questo resta dov'è, oppure viene mostrato non spuntato con il motivo.
- Gli strumenti che un'app include ma non ha scritto, come un Python incorporato o un programma di aggiornamento, non contano: i loro file appartengono a quel software, ovunque sia installato.
- Prima va l'app. Se macOS rifiuta di spostarla, i suoi dati restano dove sono.
- Non esiste alcun codice che elimini definitivamente. Tutto va nel Cestino.

## Cosa Uproot lascia stare

Uproot ti avvisa quando vede una di queste cose per l'app che stai rimuovendo, e apre per te il posto giusto:

- Le configurazioni VPN e di filtro di rete aggiunte da un'app. macOS le conserva per tutte le app insieme in un unico file protetto, quindi rimuovile in Impostazioni di Sistema, sotto VPN.
- Gli strumenti che un'app avvia al login. macOS li elenca in Generali › Elementi login ed estensioni.
- Gli elementi in background già in esecuzione. I loro file vanno nel Cestino, ma continuano a funzionare finché non esci dall'account o riavvii.

E queste non le tocca né le legge mai:

- Il tuo portachiavi. Un'app può averci salvato password o token; cerca il suo nome in Accesso Portachiavi.
- Le cartelle tra i tuoi file, come una cartella creata da un'app in Documenti.
- Le cartelle create da un installatore; una ricerca approfondita propone i singoli file dell'installatore, non le sue cartelle.

## Compilare dal sorgente

Serve Xcode 26 o versioni successive.

```sh
git clone https://github.com/jipjacob/uproot.git
cd uproot
open Uproot.xcodeproj
```

Scegli lo schema **Uproot** ed eseguilo. Il file di progetto viene generato da `project.yml` con [XcodeGen](https://github.com/yonaskolb/XcodeGen); esegui `xcodegen generate` dopo averlo modificato.

Le regole per trovare e rimuovere i file si trovano nel pacchetto `UprootCore` e hanno test propri:

```sh
cd UprootCore
swift test                              # runs against a pretend Mac in a temporary folder
swift run uproot-scan --all             # read-only: what Uproot would offer to remove for each app
swift run uproot-scan --orphans         # read-only: the Leftovers list
```

Le traduzioni si trovano in `Localization/`, un file per lingua; `python3 scripts/make-strings.py` le controlla e scrive i cataloghi di stringhe. `scripts/e2e.sh Uproot <folder>` esegue l'app compilata su un Mac simulato: esegue la scansione, rimuove e ripristina un'app fittizia. `scripts/release.sh <version>` crea lo zip per una versione.

Lo schema **Uproot Lite** è una variante in sandbox, conservata per una possibile edizione per il Mac App Store. La sandbox gli impedisce di spostare le app installate da un pacchetto di installazione e i contenitori di altre app, quindi non viene rilasciato.

## Licenza

[MIT](../../LICENSE)
