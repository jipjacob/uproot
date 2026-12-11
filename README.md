<p align="center"><b>English</b> · <a href="docs/readme/README.zh-Hans.md">简体中文</a> · <a href="docs/readme/README.zh-Hant.md">繁體中文</a> · <a href="docs/readme/README.ja.md">日本語</a> · <a href="docs/readme/README.ko.md">한국어</a> · <a href="docs/readme/README.de.md">Deutsch</a> · <a href="docs/readme/README.fr.md">Français</a> · <a href="docs/readme/README.es.md">Español</a> · <a href="docs/readme/README.pt-BR.md">Português (Brasil)</a> · <a href="docs/readme/README.it.md">Italiano</a> · <a href="docs/readme/README.nl.md">Nederlands</a> · <a href="docs/readme/README.pl.md">Polski</a> · <a href="docs/readme/README.ru.md">Русский</a> · <a href="docs/readme/README.tr.md">Türkçe</a></p>

<p align="center"><img src="docs/images/icon.png" alt="" width="128"></p>

<h1 align="center">Uproot</h1>

<p align="center">
  An app uninstaller for the Mac that takes the leftovers with it.<br>
  Native on Apple silicon, written in Swift.<br>
  <a href="https://github.com/jipjacob/uproot/releases/latest"><b>Download Uproot</b></a> · macOS 26 or later
</p>

Dragging an app to the Trash leaves its settings, caches and background items on your disk. Uproot removes the app together with everything it left behind.

- Shows what it found before anything is removed, and you choose what goes
- Moves things to the Trash, never deletes them, and helps you put them back
- Finds leftovers of apps you removed long ago
- Optional thorough search for what apps put outside the Library: command-line tools, plug-ins, dot folders
- Tells you what it can't remove, such as a VPN configuration, and where to do that
- Removes apps that need an administrator password, through Finder
- Free and open source, no accounts, no tracking, no network access
- In 14 languages: English, Chinese (Simplified and Traditional), Japanese, Korean, German, French, Spanish, Portuguese (Brazil), Italian, Dutch, Polish, Russian and Turkish

Uproot is a native SwiftUI app. It runs on Apple silicon and on Intel Macs that have macOS 26.

## Install

1. Download `Uproot-x.y.z.zip` from the [latest release](https://github.com/jipjacob/uproot/releases/latest).
2. Unzip it and drag **Uproot** to your **Applications** folder.
3. Open Uproot. macOS says it can't check the app for malicious software. Click **Done**.
4. Open **System Settings → Privacy & Security**, scroll down and click **Open Anyway** next to the Uproot message. Confirm with your password or Touch ID.
5. Open Uproot again. It asks for **Full Disk Access** and shows the steps. You can choose **Not Now**; Uproot still works, but some leftovers stay behind.

Steps 3 and 4 are needed only once. macOS asks because Uproot is free and isn't signed with a paid Apple developer certificate. Apple explains this in [Open a Mac app from an unknown developer](https://support.apple.com/guide/mac-help/open-a-mac-app-from-an-unknown-developer-mh40616/mac). All the code is here if you want to check what it does.

### Why Full Disk Access

macOS protects parts of your Library, such as the data other apps keep in their sandbox containers. Without Full Disk Access macOS refuses to let any app move those, so they would stay behind. Uproot reads these folders only to find files that belong to the app you chose.

### Updating

Download the new version and drag it to Applications, replacing the old one. Your history is kept. macOS may ask for Full Disk Access again; allow it.

## Use

**Apps** lists the apps on your Mac. Select one, or drag an app from Finder into the window. Uproot shows the app and every related file it found, grouped by kind, with sizes. Untick what you want to keep, or use **Select All**, and click **Move to Trash**.

**Thorough Search** is a button in the toolbar, off by default. With it on, Uproot also looks for:

- hidden folders in your home folder that carry the app's name, such as `~/.docker`, and folders in `~/.config` and `/Users/Shared`
- plug-ins the app installed, such as audio plug-ins and preference panes
- command-line tools in `/usr/local/bin` that are links into the app
- single files that the app's installer package put in `/Library` or `/usr/local`, read from the installer's own list

Everything a thorough search adds is marked **Thorough Search** and is not ticked for you. These places can hold settings you want to keep, or files other software uses too, so you choose.

**Leftovers** looks for files of apps that are no longer on your Mac. Nothing is ticked for you here. Each entry shows when its files last changed: a recent date means something still uses them. Entries from a developer who still has another app installed are listed separately, because that app may still use them.

**History** appears once you have removed something. It lists what went to the Trash and puts it back with one click, until you empty the Trash. Items that needed an administrator password were moved by Finder; put those back in the Trash itself with Finder's **Put Back**. History marks which ones they are.

The first time an app needs an administrator password, macOS asks whether Uproot may control Finder. Uproot uses Finder to move those items, and Finder asks for your password.

## How Uproot decides what to remove

An uninstaller that guesses can remove the wrong files. Uproot follows fixed rules:

- It only looks in the folders where apps keep their data, such as `~/Library/Caches`, `Preferences`, `Containers` and `Application Support`, and only at the items directly inside them. Your documents are never in scope.
- A file belongs to an app when it is named after the app's bundle identifier, or carries the exact name you see on the app. Uproot does not match on parts of names.
- Apple's own apps and anything named `com.apple.*` are never removed.
- When another installed app could own a file, it stays, or it is shown unticked with the reason.
- Helpers an app embeds but did not write, such as a bundled Python or an updater, do not count: their files belong to that software wherever else it is installed.
- The app goes first. If macOS refuses to move it, its data stays where it is.
- There is no code that deletes permanently. Everything goes to the Trash.

## What Uproot leaves alone

Uproot tells you when it sees one of these for the app you are removing, and opens the right place for you:

- VPN and network filter configurations an app added. macOS keeps those for all apps together in one protected file, so remove them in System Settings under VPN.
- Helpers an app starts at login. macOS lists those under General › Login Items & Extensions.
- Background items that are already running. Their files go to the Trash, but they keep running until you log out or restart.

And these it never touches or reads:

- Your keychain. An app may have stored passwords or tokens there; look for its name in Keychain Access.
- Folders among your own files, such as a folder an app made in Documents.
- Folders that an installer created; a thorough search offers the installer's single files, not its folders.

## Build from source

You need Xcode 26 or later.

```sh
git clone https://github.com/jipjacob/uproot.git
cd uproot
open Uproot.xcodeproj
```

Choose the **Uproot** scheme and run. The project file is generated from `project.yml` with [XcodeGen](https://github.com/yonaskolb/XcodeGen); run `xcodegen generate` after you change it.

The rules for finding and removing files live in the `UprootCore` package and have their own tests:

```sh
cd UprootCore
swift test                              # runs against a pretend Mac in a temporary folder
swift run uproot-scan --all             # read-only: what Uproot would offer to remove for each app
swift run uproot-scan --orphans         # read-only: the Leftovers list
```

Translations live in `Localization/`, one file per language; `python3 scripts/make-strings.py` checks them and writes the string catalogs. `scripts/e2e.sh Uproot <folder>` runs the built app against a pretend Mac: it scans, removes and restores one dummy app. `scripts/release.sh <version>` builds the zip for a release.

The **Uproot Lite** scheme is a sandboxed variant, kept for a possible Mac App Store edition. The sandbox stops it from moving apps installed by an installer package and other apps' containers, so it is not released.

## License

[MIT](LICENSE)
