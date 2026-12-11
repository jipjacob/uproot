import Foundation
import Testing
@testable import UprootCore

private let lib = "Users/tester/Library"

@Suite struct ThoroughSearchTests {
    /// Everything a thorough search adds, plus look-alikes and personal files it must leave alone.
    private func populate(_ f: Fixture) throws -> AppBundle {
        let app = try f.app("Acme Editor", id: "com.acme.editor")
        try f.file("Preferences/com.acme.editor.plist")
        try f.folder(".acme-editor", in: f.home)
        try f.folder(".config/Acme Editor", in: f.home)
        try f.folder(".local/share/com.acme.editor", in: f.home)
        try f.folder("Acme Editor", in: f.roots.sharedFolder)
        try f.folder("PreferencePanes/Acme Editor.prefPane")
        try f.folder("Audio/Plug-Ins/HAL/com.acme.editor.driver", in: f.roots.systemLibrary)
        try FileManager.default.createSymbolicLink(
            at: f.roots.localBin!.appending(path: "acme"), withDestinationURL: app.url.appending(path: "Contents/MacOS/Acme Editor"))
        try f.file("acme-editor", in: f.roots.pathsDir, contents: Data("\(app.url.path)/Contents/Resources/bin\n".utf8))
        // must never be offered
        try f.folder(".ssh", in: f.home)
        try f.file(".zshrc", in: f.home)
        try f.folder(".acme-editor-backup", in: f.home)
        try f.folder("Documents/Acme Editor", in: f.home)
        try f.folder("Acme Editor", in: f.home)
        try f.folder(".config/other-tool", in: f.home)
        try f.folder("PreferencePanes/Other.prefPane")
        try FileManager.default.createSymbolicLink(at: f.roots.localBin!.appending(path: "other"), withDestinationURL: f.base.appending(path: "opt/other"))
        try f.file("other", in: f.roots.pathsDir, contents: Data("/opt/other/bin\n".utf8))
        return app
    }

    @Test func offByDefaultFindsNoneOfIt() throws {
        let f = try Fixture()
        let app = try populate(f)

        #expect(f.relative(try f.scan(app).items) == ["Applications/Acme Editor.app", "\(lib)/Preferences/com.acme.editor.plist"])
    }

    @Test func findsTheExtraPlacesAndTicksNoneOfThem() throws {
        let f = try Fixture()
        let app = try populate(f)

        let items = try f.scan(app, thorough: true).items

        let extra = items.filter { !$0.preselected }
        #expect(f.relative(extra) == [
            "Users/tester/.acme-editor", "Users/tester/.config/Acme Editor", "Users/tester/.local/share/com.acme.editor",
            "Users/Shared/Acme Editor", "\(lib)/PreferencePanes/Acme Editor.prefPane",
            "Library/Audio/Plug-Ins/HAL/com.acme.editor.driver", "usr/local/bin/acme", "etc/paths.d/acme-editor",
        ])
        #expect(f.relative(items.filter(\.preselected)) == ["Applications/Acme Editor.app", "\(lib)/Preferences/com.acme.editor.plist"])
        #expect(Set(extra.map(\.category)) == [.homeFiles, .plugins, .commandLine])
        // Marked, so the app can say which ones only a thorough search found.
        #expect(extra.allSatisfy(\.fromThoroughSearch) && !items.filter(\.preselected).contains(where: \.fromThoroughSearch))
    }

    /// A link written as a relative path, or through a folder that is itself a link, still counts.
    @Test func linksIntoTheAppAreFollowedByTheSystem() throws {
        let f = try Fixture()
        let app = try f.app("Acme Editor", id: "com.acme.editor")
        let fm = FileManager.default
        try fm.createSymbolicLink(atPath: f.roots.localBin!.appending(path: "relative").path,
                                  withDestinationPath: "../../../Applications/Acme Editor.app/Contents/MacOS/Acme Editor")
        let alias = f.base.appending(path: "alias-to-applications")
        try fm.createSymbolicLink(at: alias, withDestinationURL: f.applications)
        try fm.createSymbolicLink(atPath: f.roots.localBin!.appending(path: "through-alias").path,
                                  withDestinationPath: alias.path + "/Acme Editor.app/Contents/MacOS/Acme Editor")
        try fm.createSymbolicLink(atPath: f.roots.localBin!.appending(path: "dangling").path, withDestinationPath: "/nowhere/Acme Editor.app/x")

        let links = try f.scan(app, thorough: true).items.filter { $0.reason == .linkIntoApp }

        #expect(f.relative(links) == ["usr/local/bin/relative", "usr/local/bin/through-alias"])
    }

    @Test func installedFilesAreOnlySingleFilesOutsideBundlesAndSystemState() throws {
        let f = try Fixture()
        let library = f.roots.systemLibrary
        let fm = FileManager.default
        let allowed = [try f.file("Application Support/Acme/acme.cfg", in: library), try f.file("usr/local/bin/acme", in: f.base),
                       try f.file("acme", in: f.roots.pathsDir)]
        try fm.createSymbolicLink(at: f.home.appending(path: "Library-link"), withDestinationURL: f.home)
        let refused: [(URL, SafetyPolicy.Refusal)] = [
            (try f.folder("Application Support/Acme Folder", in: library), .invalidPath),
            (try f.file("Application Support/Acme/Acme.app/Contents/MacOS/acme", in: library), .outsideKnownLocations),
            (try f.file("Audio/Plug-Ins/HAL/Acme.driver/Contents/Info.plist", in: library), .outsideKnownLocations),
            (try f.file("Keychains/System.keychain.acme", in: library), .outsideKnownLocations),
            (try f.file("Frameworks/libacme.dylib", in: library), .outsideKnownLocations),
            (try f.file("Preferences/SystemConfiguration/preferences.plist", in: library), .outsideKnownLocations),
            (try f.file("Application Support/com.apple.acme/x.plist", in: library), .outsideKnownLocations),
            (try f.file("Documents/acme.txt", in: f.home), .outsideKnownLocations),
            (try f.file("acme-in-home.txt", in: f.base.appending(path: "Library/../Users/tester")), .invalidPath),
        ]
        for url in allowed {
            #expect(throws: Never.self, "\(url.path)") { try f.thoroughPolicy.approve(installedFile: url) }
        }
        for (url, refusal) in refused {
            #expect(throws: refusal, "\(url.path)") { try f.thoroughPolicy.approve(installedFile: url) }
        }
        // Without a thorough search no installed file is approved at all.
        #expect(throws: SafetyPolicy.Refusal.outsideKnownLocations) { try f.policy.approve(installedFile: allowed[0]) }
    }

    /// Between scan and removal an installed file is swapped for a folder of the same name.
    @Test func swappedForAFolderIsNotMoved() async throws {
        let f = try Fixture()
        let file = try f.file("Application Support/Acme/acme editor.cfg", in: f.roots.systemLibrary)
        let approved = try f.thoroughPolicy.approve(installedFile: file)
        try FileManager.default.removeItem(at: file)
        try f.folder("Application Support/Acme/acme editor.cfg", in: f.roots.systemLibrary)

        #expect(!f.thoroughPolicy.stillApproves(approved))
    }

    @Test func linksAndPathsFilesMustPointExactlyIntoTheApp() throws {
        let f = try Fixture()
        let app = try f.app("Acme Editor", id: "com.acme.editor")
        let backup = f.applications.appending(path: "Acme Editor.app.bak/tool")
        try f.file("Acme Editor.app.bak/tool", in: f.applications)
        try FileManager.default.createSymbolicLink(at: f.roots.localBin!.appending(path: "backup"), withDestinationURL: backup)
        try f.file("sneaky", in: f.roots.pathsDir, contents: Data("\(app.url.path)/../Other.app/bin\n".utf8))
        try f.file("backup", in: f.roots.pathsDir, contents: Data("\(app.url.path).bak/bin\n".utf8))

        #expect(try f.scan(app, thorough: true).items.filter { $0.reason == .linkIntoApp }.isEmpty)
    }

    @Test func policyOnlyOpensTheExtraPlacesWhenAskedTo() throws {
        let f = try Fixture()
        _ = try populate(f)
        let dotFolder = f.home.appending(path: ".acme-editor")

        #expect(throws: SafetyPolicy.Refusal.self) { try f.policy.approve(leftover: dotFolder) }
        #expect(throws: Never.self) { try f.thoroughPolicy.approve(leftover: dotFolder) }
        // Even a thorough search never reaches these.
        let refused: [(URL, SafetyPolicy.Refusal)] = [
            (f.home.appending(path: "Documents"), .invalidPath),
            (f.home.appending(path: "Acme Editor"), .invalidPath),
            (f.home.appending(path: "Documents/Acme Editor"), .outsideKnownLocations),
            (f.home.appending(path: ".ssh"), .protectedName),
            (f.home.appending(path: ".Trash"), .protectedName),
            (f.home.appending(path: ".config"), .protectedName),
            (f.home.appending(path: ".local"), .protectedName),
            (f.home.appending(path: ".com.apple.thing"), .protectedName),
            (f.home.appending(path: ".zshrc"), .protectedName),
            (f.home.appending(path: ".gitconfig"), .protectedName),
            (f.home.appending(path: ".docker"), .protectedName),
            (f.home.appending(path: ".bash_history"), .protectedName),
            (f.home.appending(path: ".."), .invalidPath),
            (f.home.appending(path: ".config/.hidden"), .invalidPath),
        ]
        for (url, refusal) in refused {
            #expect(throws: refusal, "\(url.path)") { try f.thoroughPolicy.approve(leftover: url) }
        }
        // The folders that are searched are themselves never a leftover.
        for url in [f.roots.sharedFolder!, f.roots.localBin!, f.roots.pathsDir!, f.library.appending(path: "PreferencePanes")] {
            #expect(throws: SafetyPolicy.Refusal.self, "\(url.path)") { try f.thoroughPolicy.approve(leftover: url) }
        }
    }

    @Test func installerFilesComeFromTheReceiptAndOnlyFilesInSystemAreas() throws {
        let f = try Fixture()
        let app = try f.app("Acme Editor", id: "com.acme.editor")
        let daemon = try f.file("LaunchDaemons/com.acme.editor.daemon.plist", in: f.roots.systemLibrary)
        let tool = try f.file("usr/local/bin/acmetool", in: f.base)
        let framework = try f.file("Frameworks/Acme.framework/Versions/A/Acme", in: f.roots.systemLibrary)
        let helper = try f.file("Application Support/AcmeShared/Acme Editor Agent", in: f.roots.systemLibrary)
        let sibling = try f.file("Application Support/AcmeShared/acme-sync", in: f.roots.systemLibrary)
        let document = try f.file("Documents/installed-by-pkg.txt", in: f.home)
        let apple = try f.file("Preferences/com.apple.something.plist", in: f.roots.systemLibrary)
        let unrelated = try f.file("usr/local/bin/unrelatedtool", in: f.base)
        for name in ["com.acme.editor", "com.acme.helperpkg", "com.acme.otherproduct", "org.else.thing"] {
            try f.file("\(name).bom", in: f.roots.receipts)
            try f.file("\(name).plist", in: f.roots.receipts)
        }
        var opened: [String] = []
        let receiptFiles = { (bom: URL) -> [String] in
            opened.append(bom.lastPathComponent)
            switch bom.lastPathComponent {
            case "com.acme.editor.bom":       // named after the app
                return [app.url.path + "/Contents/MacOS/Acme Editor", tool.path, framework.path, document.path, apple.path,
                        f.roots.systemLibrary.appending(path: "Frameworks").path, f.base.appending(path: "usr/local/bin/gone").path]
            case "com.acme.helperpkg.bom":    // same vendor, and its list contains something already found for the app
                return [daemon.path, helper.path, sibling.path]
            case "com.acme.otherproduct.bom": // same vendor, nothing in common
                return [unrelated.path]
            default:
                return [unrelated.path]
            }
        }

        let items = try f.scan(app, thorough: true, receiptFiles: receiptFiles).items

        let fromReceipts = items.filter { $0.reason == .installerReceipt }
        // Not offered: a file inside a framework, a file in Documents, Apple's file, and from the receipt that is
        // only linked to the app by its contents, a file that does not carry the app's name.
        #expect(f.relative(fromReceipts) == [
            "usr/local/bin/acmetool", "Library/Application Support/AcmeShared/Acme Editor Agent",
            "private/var/db/receipts/com.acme.helperpkg.bom", "private/var/db/receipts/com.acme.helperpkg.plist",
        ])
        #expect(fromReceipts.allSatisfy { !$0.preselected && $0.fromThoroughSearch })
        // Receipts of other vendors are not even opened.
        #expect(opened.sorted() == ["com.acme.editor.bom", "com.acme.helperpkg.bom", "com.acme.otherproduct.bom"])
        // Without a thorough search no receipt is opened at all.
        opened = []
        _ = try f.scan(app, receiptFiles: receiptFiles)
        #expect(opened.isEmpty)
        #expect(f.exists(unrelated) && f.exists(document))
    }

    /// A suite package that also installs another app: which files are whose is unknown, so none are offered.
    @Test func suiteReceiptThatInstallsAnotherAppOffersNothing() throws {
        let f = try Fixture()
        let app = try f.app("Acme Editor", id: "com.acme.editor")
        let other = try f.app("Acme Player", id: "com.acme.player")
        let shared = try f.file("Application Support/Acme/acme editor shared.dat", in: f.roots.systemLibrary)
        try f.file("com.acme.suite.bom", in: f.roots.receipts)
        let receiptFiles = { (_: URL) in [app.url.path + "/Contents/Info.plist", other.url.path + "/Contents/Info.plist", shared.path] }

        let items = try f.scan(app, thorough: true, receiptFiles: receiptFiles).items

        #expect(!items.contains { $0.reason == .installerReceipt })
    }

    /// Lists made by Apple's own tools are read the way the scanner expects.
    @Test func readsARealInstallerReceipt() throws {
        let f = try Fixture()
        let payload = f.base.appending(path: "payload")
        try f.file("Library/LaunchDaemons/com.acme.daemon.plist", in: payload)
        try f.file("usr/local/bin/acme tool", in: payload)
        let bom = f.roots.receipts.appending(path: "com.acme.pkg.bom")
        let process = Process()
        process.executableURL = URL(filePath: "/usr/bin/mkbom")
        process.arguments = [payload.path, bom.path]
        try process.run()
        process.waitUntilExit()
        try PropertyListSerialization.data(fromPropertyList: ["InstallPrefixPath": "/", "PackageIdentifier": "com.acme.pkg"],
                                           format: .xml, options: 0).write(to: bom.deletingPathExtension().appendingPathExtension("plist"))

        let files = InstallerReceipts.files(bom)

        #expect(Set(files) == ["/Library/LaunchDaemons/com.acme.daemon.plist", "/usr/local/bin/acme tool"])
    }

    @Test func thoroughItemsAreRemovedAndRestoredOnlyUnderAThoroughPolicy() async throws {
        let f = try Fixture()
        let app = try populate(f)
        let items = try f.scan(app, thorough: true).items.filter { $0.category != .application }

        // A policy that was not asked to be thorough refuses the extra items at the last moment.
        let strict = await Remover(policy: f.policy, trash: f.fakeTrash).remove(items, appName: "x", bundleID: nil)
        #expect(strict.record?.items.count == 1 && strict.failures.count == items.count - 1)

        let rest = try f.scan(app, thorough: true).items.filter { $0.category != .application }
        let outcome = await Remover(policy: f.thoroughPolicy, trash: f.fakeTrash).remove(rest, appName: "x", bundleID: nil)
        #expect(outcome.failures.isEmpty && outcome.record?.items.count == rest.count)
        #expect(!rest.contains { f.exists($0.url) })
        #expect(f.exists(f.home.appending(path: ".ssh")) && f.exists(f.home.appending(path: "Documents/Acme Editor/data.bin")))

        #expect(Restorer(policy: f.thoroughPolicy).restore(try #require(outcome.record)).isEmpty)
        #expect(rest.allSatisfy { (try? FileManager.default.attributesOfItem(atPath: $0.url.path)) != nil })
    }
}

/// Stands in for one configuration in the keyed archive; archived under the class name macOS uses.
@objc(UprootTestArchiveEntry) final class ArchiveEntry: NSObject, NSCoding {
    let key: String, value: String
    init(_ key: String, _ value: String) { self.key = key; self.value = value }
    func encode(with coder: NSCoder) { coder.encode(value as NSString, forKey: key) }
    init?(coder: NSCoder) { nil }
}

@Suite struct HintTests {
    /// A keyed archive shaped like macOS's VPN store: configurations with an owner, and firewall rules that
    /// merely mention other apps.
    static func networkStore(configurationsOf owners: [String], firewallKnows others: [String]) throws -> Data {
        let archiver = NSKeyedArchiver(requiringSecureCoding: false)
        let entries = owners.map { owner -> ArchiveEntry in
            archiver.setClassName("NEConfiguration", for: ArchiveEntry.self)
            return ArchiveEntry("Application", owner)
        }
        archiver.encode(entries as NSArray, forKey: "configurations")
        archiver.encode(others as NSArray, forKey: "SigningIdentifiers")
        archiver.finishEncoding()
        return archiver.encodedData
    }

    @Test func tellsWhatUprootCannotRemove() throws {
        let f = try Fixture()
        let app = try f.app("Acme Editor", id: "com.acme.editor", nested: ["com.acme.editor.tunnel"])
        try f.folder("Contents/Library/LoginItems/AcmeLauncher.app", in: app.url)
        try f.file("Preferences/com.apple.networkextension.plist", in: f.roots.systemLibrary,
                   contents: Self.networkStore(configurationsOf: ["com.acme.editor.tunnel", "com.other.vpn"], firewallKnows: ["com.plain.app"]))
        #expect(try f.scan(app).hints == [.vpnConfiguration, .loginItem])
    }

    @Test func noHintsForAnAppThatLeftNothingOfTheKind() throws {
        let f = try Fixture()
        let app = try f.app("Plain", id: "com.plain.app")
        // The store names this app only in a firewall rule, not as owner of a configuration.
        try f.file("Preferences/com.apple.networkextension.plist", in: f.roots.systemLibrary,
                   contents: Self.networkStore(configurationsOf: ["com.other.vpn"], firewallKnows: ["com.plain.app"]))

        #expect(try f.scan(app).hints.isEmpty)
    }
}

@Suite struct EmbeddedHelperTests {
    /// An app that ships somebody else's runtime inside it must not claim that software's files.
    @Test func helpersFromAnotherNamespaceClaimNothing() throws {
        let f = try Fixture()
        let app = try f.app("KiCad", id: "org.kicad.kicad", nested: ["org.kicad.kicad.helper", "org.python.python", "org.sparkle-project.Sparkle.Autoupdate"])
        try f.file("Preferences/org.kicad.kicad.plist")
        try f.file("Preferences/org.kicad.kicad.helper.plist")
        try f.file("Preferences/org.python.python.plist")
        try f.folder("Caches/org.sparkle-project.Sparkle.Autoupdate")
        try f.file("org.python.Python.PythonFramework-3.13.bom", in: f.roots.receipts)
        var opened: [String] = []

        let items = try f.scan(app, thorough: true, receiptFiles: { opened.append($0.lastPathComponent); return [] }).items

        #expect(f.relative(items) == ["Applications/KiCad.app", "\(lib)/Preferences/org.kicad.kicad.plist",
                                      "\(lib)/Preferences/org.kicad.kicad.helper.plist"])
        #expect(opened.isEmpty)
    }

    @Test(arguments: [
        (["com.acme.editor", "com.acme.editor.helper", "com.acme.sync", "org.python.python"], nil, ["com.acme.editor", "com.acme.editor.helper", "com.acme.sync"]),
        (["com.acme.editor", "team123456.com.acme.browser-helper", "team123456.org.other.thing"], "TEAM123456", ["com.acme.editor", "team123456.com.acme.browser-helper"]),
        (["acme.editor", "acme.editor.helper", "acme.other"], nil, ["acme.editor", "acme.editor.helper"]),
        (["com.github.someone.tool", "com.github.someone.tool.helper", "com.github.electron.helper"], nil,
         ["com.github.someone.tool", "com.github.someone.tool.helper"]),
        ([], nil, []),
    ] as [([String], String?, [String])])
    func ownNamespace(identifiers: [String], team: String?, expected: [String]) {
        #expect(LeftoverScanner.ownNamespace(identifiers, teamID: team) == expected)
    }
}
