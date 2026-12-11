<p align="center"><a href="../../README.md">English</a> · <a href="README.zh-Hans.md">简体中文</a> · <a href="README.zh-Hant.md">繁體中文</a> · <a href="README.ja.md">日本語</a> · <a href="README.ko.md">한국어</a> · <a href="README.de.md">Deutsch</a> · <b>Français</b> · <a href="README.es.md">Español</a> · <a href="README.pt-BR.md">Português (Brasil)</a> · <a href="README.it.md">Italiano</a> · <a href="README.nl.md">Nederlands</a> · <a href="README.pl.md">Polski</a> · <a href="README.ru.md">Русский</a> · <a href="README.tr.md">Türkçe</a></p>

<p align="center"><img src="../images/icon.png" alt="" width="128"></p>

<h1 align="center">Uproot</h1>

<p align="center">
  Un désinstalleur d’apps pour Mac qui emporte aussi les restes.<br>
  Natif sur Apple silicon, écrit en Swift.<br>
  <a href="https://github.com/jipjacob/uproot/releases/latest"><b>Télécharger Uproot</b></a> · macOS 26 ou version ultérieure
</p>

Faire glisser une app vers la corbeille laisse ses réglages, ses caches et ses éléments en arrière-plan sur votre disque. Uproot retire l’app avec tout ce qu’elle a laissé derrière elle.

- Montre ce qu’il a trouvé avant que quoi que ce soit soit retiré, et c’est vous qui choisissez ce qui part
- Place les éléments dans la corbeille, ne les supprime jamais définitivement, et vous aide à les remettre
- Trouve les restes d’apps que vous avez retirées il y a longtemps
- Recherche approfondie facultative de ce que les apps placent en dehors de la Bibliothèque : outils en ligne de commande, modules, dossiers commençant par un point
- Vous indique ce qu’il ne peut pas retirer, comme une configuration VPN, et où le faire
- Retire aussi, via le Finder, les apps qui nécessitent un mot de passe administrateur
- Gratuit et open source, sans compte, sans suivi, sans accès au réseau
- En 14 langues : anglais, chinois (simplifié et traditionnel), japonais, coréen, allemand, français, espagnol, portugais (Brésil), italien, néerlandais, polonais, russe et turc

Uproot est une app SwiftUI native. Elle fonctionne sur Apple silicon et sur les Mac Intel sous macOS 26.

## Installation

1. Téléchargez `Uproot-x.y.z.zip` depuis la [dernière version](https://github.com/jipjacob/uproot/releases/latest).
2. Décompressez-le et faites glisser **Uproot** dans votre dossier **Applications**.
3. Ouvrez Uproot. macOS indique qu’il ne peut pas vérifier que l’app est exempte de logiciels malveillants. Cliquez sur **Terminé**.
4. Ouvrez **Réglages Système → Confidentialité et sécurité**, faites défiler vers le bas et cliquez sur **Ouvrir quand même** à côté du message concernant Uproot. Confirmez avec votre mot de passe ou Touch ID.
5. Rouvrez Uproot. L’app demande l’**accès complet au disque** et affiche les étapes. Vous pouvez choisir **Plus tard** ; Uproot fonctionne quand même, mais certains restes subsistent.

Les étapes 3 et 4 ne sont nécessaires qu’une seule fois. macOS pose la question parce qu’Uproot est gratuit et n’est pas signé avec un certificat de développeur Apple payant. Apple l’explique dans [Ouvrir une app Mac d’un développeur non identifié](https://support.apple.com/guide/mac-help/open-a-mac-app-from-an-unknown-developer-mh40616/mac). Tout le code est ici si vous voulez vérifier ce qu’il fait.

### Pourquoi l’accès complet au disque

macOS protège certaines parties de votre Bibliothèque, comme les données que d’autres apps conservent dans leurs conteneurs du bac à sable. Sans l’accès complet au disque, macOS interdit à toute app de les déplacer ; elles subsisteraient donc. Uproot ne lit ces dossiers que pour trouver les fichiers qui appartiennent à l’app que vous avez choisie.

### Mise à jour

Téléchargez la nouvelle version et faites-la glisser dans Applications, en remplaçant l’ancienne. Votre historique est conservé. macOS peut redemander l’accès complet au disque ; autorisez-le.

## Utilisation

**Apps** liste les apps de votre Mac. Sélectionnez-en une, ou faites glisser une app depuis le Finder dans la fenêtre. Uproot affiche l’app et chaque fichier associé qu’il a trouvé, regroupés par type, avec leur taille. Décochez ce que vous voulez garder, ou utilisez **Tout sélectionner**, puis cliquez sur **Placer dans la corbeille**.

**Recherche approfondie** est un bouton de la barre d’outils, désactivé par défaut. Lorsqu’elle est activée, Uproot cherche aussi :

- les dossiers masqués de votre dossier personnel qui portent le nom de l’app, comme `~/.docker`, ainsi que les dossiers de `~/.config` et `/Users/Shared`
- les modules installés par l’app, comme les modules audio et les panneaux de préférences
- les outils en ligne de commande de `/usr/local/bin` qui sont des liens vers l’app
- les fichiers isolés que le paquet d’installation de l’app a placés dans `/Library` ou `/usr/local`, lus dans la liste propre à l’installateur

Tout ce qu’ajoute une recherche approfondie est marqué **Recherche approfondie** et n’est pas coché pour vous. Ces emplacements peuvent contenir des réglages que vous voulez garder, ou des fichiers qu’utilisent aussi d’autres logiciels ; c’est donc vous qui choisissez.

**Restes** cherche les fichiers d’apps qui ne sont plus sur votre Mac. Rien n’y est coché pour vous. Chaque entrée indique quand ses fichiers ont été modifiés pour la dernière fois : une date récente signifie que quelque chose les utilise encore. Les entrées d’un développeur dont une autre app est toujours installée sont listées séparément, car cette app peut encore les utiliser.

**Historique** apparaît dès que vous avez retiré quelque chose. Il liste ce qui est allé dans la corbeille et le remet en un clic, tant que vous n’avez pas vidé la corbeille. Les éléments qui ont nécessité un mot de passe administrateur ont été déplacés par le Finder ; remettez-les depuis la corbeille elle-même avec la commande **Remettre** du Finder. L’historique indique lesquels c’est.

La première fois qu’une app nécessite un mot de passe administrateur, macOS demande si Uproot peut contrôler le Finder. Uproot utilise le Finder pour déplacer ces éléments, et le Finder demande votre mot de passe.

## Comment Uproot décide ce qu’il retire

Un désinstalleur qui devine peut retirer les mauvais fichiers. Uproot suit des règles fixes :

- Il ne regarde que dans les dossiers où les apps conservent leurs données, comme `~/Library/Caches`, `Preferences`, `Containers` et `Application Support`, et seulement les éléments situés directement dedans. Vos documents ne sont jamais concernés.
- Un fichier appartient à une app lorsqu’il porte le nom de l’identifiant de bundle de l’app, ou le nom exact que vous voyez sur l’app. Uproot ne se fie pas à des fragments de noms.
- Les apps d’Apple et tout ce qui s’appelle `com.apple.*` ne sont jamais retirés.
- Quand une autre app installée pourrait posséder un fichier, il reste en place, ou il est affiché non coché avec la raison.
- Les outils qu’une app embarque sans les avoir écrits, comme un Python intégré ou un programme de mise à jour, ne comptent pas : leurs fichiers appartiennent à ce logiciel, où qu’il soit installé par ailleurs.
- L’app passe en premier. Si macOS refuse de la déplacer, ses données restent où elles sont.
- Aucun code ne supprime définitivement. Tout va dans la corbeille.

## Ce qu’Uproot laisse tranquille

Uproot vous prévient quand il voit l’un de ces éléments pour l’app que vous retirez, et ouvre le bon endroit pour vous :

- Les configurations VPN et de filtre réseau ajoutées par une app. macOS les conserve pour toutes les apps ensemble dans un fichier protégé ; retirez-les donc dans Réglages Système, sous VPN.
- Les outils qu’une app lance à l’ouverture de session. macOS les liste dans Général › Ouverture et extensions.
- Les éléments en arrière-plan déjà en cours d’exécution. Leurs fichiers vont dans la corbeille, mais ils continuent de tourner jusqu’à la fermeture de session ou au redémarrage.

Et ceux-ci, il n’y touche jamais et ne les lit jamais :

- Votre trousseau. Une app peut y avoir enregistré des mots de passe ou des jetons ; cherchez son nom dans Trousseau d’accès.
- Les dossiers parmi vos propres fichiers, comme un dossier créé par une app dans Documents.
- Les dossiers créés par un installateur ; une recherche approfondie propose les fichiers isolés de l’installateur, pas ses dossiers.

## Compiler à partir des sources

Vous avez besoin de Xcode 26 ou version ultérieure.

```sh
git clone https://github.com/jipjacob/uproot.git
cd uproot
open Uproot.xcodeproj
```

Choisissez le schéma **Uproot** et lancez-le. Le fichier de projet est généré à partir de `project.yml` avec [XcodeGen](https://github.com/yonaskolb/XcodeGen) ; exécutez `xcodegen generate` après l’avoir modifié.

Les règles de recherche et de retrait des fichiers se trouvent dans le paquet `UprootCore` et ont leurs propres tests :

```sh
cd UprootCore
swift test                              # runs against a pretend Mac in a temporary folder
swift run uproot-scan --all             # read-only: what Uproot would offer to remove for each app
swift run uproot-scan --orphans         # read-only: the Leftovers list
```

Les traductions se trouvent dans `Localization/`, un fichier par langue ; `python3 scripts/make-strings.py` les vérifie et écrit les catalogues de chaînes. `scripts/e2e.sh Uproot <folder>` exécute l’app compilée sur un Mac simulé : elle analyse, retire et restaure une app factice. `scripts/release.sh <version>` construit le zip d’une version.

Le schéma **Uproot Lite** est une variante en bac à sable, conservée pour une éventuelle édition Mac App Store. Le bac à sable l’empêche de déplacer les apps installées par un paquet d’installation et les conteneurs d’autres apps ; elle n’est donc pas publiée.

## Licence

[MIT](../../LICENSE)
