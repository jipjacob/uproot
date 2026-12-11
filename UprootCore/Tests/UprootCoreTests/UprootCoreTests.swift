import Foundation
import Testing
@testable import UprootCore

private let lib = "Users/tester/Library"

@Suite struct ScannerTests {
    @Test func findsLeftoversInEveryLocation() throws {
        let f = try Fixture()
        let app = try f.app("Acme Editor", id: "com.acme.editor", nested: ["com.acme.editor.share"])
        try f.file("Preferences/com.acme.editor.plist")
        try f.file("Preferences/com.acme.editor.helper.plist")
        try f.file("Preferences/ByHost/com.acme.editor.0A1B2C.plist")
        try f.folder("Caches/com.acme.editor")
        try f.folder("Application Support/Acme Editor")
        try f.folder("Containers/com.acme.editor.share")
        try f.folder("Saved Application State/com.acme.editor.savedState")
        try f.file("HTTPStorages/com.acme.editor.binarycookies")
        try f.folder("Logs/Acme Editor")
        try f.file("Logs/DiagnosticReports/Acme Editor-2026-01-02-101010.ips")
        try f.file("LaunchDaemons/com.acme.editor.daemon.plist", in: f.roots.systemLibrary)
        try f.file("com.acme.editor.bom", in: f.roots.receipts)

        let result = try f.scan(app)

        #expect(f.relative(result.items) == [
            "Applications/Acme Editor.app",
            "\(lib)/Preferences/com.acme.editor.plist",
            "\(lib)/Preferences/com.acme.editor.helper.plist",
            "\(lib)/Preferences/ByHost/com.acme.editor.0A1B2C.plist",
            "\(lib)/Caches/com.acme.editor",
            "\(lib)/Application Support/Acme Editor",
            "\(lib)/Containers/com.acme.editor.share",
            "\(lib)/Saved Application State/com.acme.editor.savedState",
            "\(lib)/HTTPStorages/com.acme.editor.binarycookies",
            "\(lib)/Logs/Acme Editor",
            "\(lib)/Logs/DiagnosticReports/Acme Editor-2026-01-02-101010.ips",
            "Library/LaunchDaemons/com.acme.editor.daemon.plist",
            "private/var/db/receipts/com.acme.editor.bom",
        ])
        #expect(result.items.first?.category == .application)
        #expect(result.items.allSatisfy { $0.preselected })
        #expect(result.items.allSatisfy { $0.size > 0 })
    }

    @Test func leavesLookalikesAlone() throws {
        let f = try Fixture()
        let app = try f.app("Acme Editor", id: "com.acme.editor")
        try f.file("Preferences/com.acme.editor2.plist")
        try f.file("Preferences/com.acme.editorpro.plist")
        try f.file("Preferences/com.acme.plist")
        try f.file("Preferences/org.other.com.acme.editor.plist")
        try f.folder("Application Support/Acme Editor Pro")
        try f.folder("Application Support/Acme")
        try f.folder("Application Support/My Acme Editor")
        try f.folder("Caches/com.acmecorp.editor")
        try f.file("Logs/DiagnosticReports/Acme Editor Pro-2026-01-02-101010.ips")

        let result = try f.scan(app)

        #expect(f.relative(result.items) == ["Applications/Acme Editor.app"])
    }

    @Test func moreSpecificInstalledAppKeepsItsFiles() throws {
        let f = try Fixture()
        let editor = try f.app("Acme Editor", id: "com.acme.editor")
        let pro = try f.app("Acme Pro", id: "com.acme.editor.pro")
        try f.file("Preferences/com.acme.editor.plist")
        try f.file("Preferences/com.acme.editor.pro.plist")

        #expect(f.relative(try f.scan(editor).items)
            == ["Applications/Acme Editor.app", "\(lib)/Preferences/com.acme.editor.plist"])
        let proItems = try f.scan(pro).items
        #expect(f.relative(proItems) == ["Applications/Acme Pro.app", "\(lib)/Preferences/com.acme.editor.pro.plist"])
        // Found, but left unticked: the shorter identifier of the other app claims it too.
        #expect(proItems.map(\.reason) == [.application, .contestedID] && proItems.map(\.preselected) == [true, false])
    }

    @Test func appRegisteredOutsideTheApplicationFoldersKeepsItsFiles() throws {
        let f = try Fixture()
        let app = try f.app("Acme Editor", id: "com.acme.editor")
        let beta = try f.app("Acme Beta", id: "com.acme.editor.beta", in: f.base.appending(path: "Volumes/External"))
        try f.file("Preferences/com.acme.editor.plist")
        try f.file("Preferences/com.acme.editor.beta.plist")
        try f.folder("Caches/com.acme.editor.beta.helper")
        try f.folder("Caches/com.acme.editor.helper")
        let locate = { (id: String) in
            id == "com.acme.editor.beta" ? [beta.url] : id == "com.acme.editor.helper" ? [app.url.appending(path: "Contents/Helpers/H.app")] : []
        }

        #expect(f.relative(try f.scan(app, locate: locate).items) == [
            "Applications/Acme Editor.app", "\(lib)/Preferences/com.acme.editor.plist", "\(lib)/Caches/com.acme.editor.helper",
        ])
    }

    @Test func findsDataInsideTheVendorFolderButNeverTheFolderItself() throws {
        let f = try Fixture()
        let chrome = try f.app("Google Chrome", id: "com.google.Chrome")
        try f.folder("Application Support/Google/Chrome")
        try f.folder("Application Support/Google/Drive")
        try f.folder("Application Support/Google/com.google.Chrome.cache")
        try f.folder("Caches/Google/Chrome")
        try f.folder("Application Support/Other/Chrome")

        #expect(f.relative(try f.scan(chrome).items) == [
            "Applications/Google Chrome.app",
            "\(lib)/Application Support/Google/Chrome",
            "\(lib)/Application Support/Google/com.google.Chrome.cache",
            "\(lib)/Caches/Google/Chrome",
        ])

        let nested = f.library.appending(path: "Application Support/Google/Chrome")
        #expect(throws: SafetyPolicy.Refusal.outsideKnownLocations) { try f.policy.approve(leftover: nested) }
        #expect(throws: SafetyPolicy.Refusal.outsideKnownLocations) { try f.policy.approve(leftover: nested, insideVendorFolder: "mozilla") }
        #expect(throws: SafetyPolicy.Refusal.outsideKnownLocations) {
            try f.policy.approve(leftover: f.library.appending(path: "Preferences/Google/Chrome"), insideVendorFolder: "google")
        }
        #expect(throws: SafetyPolicy.Refusal.protectedName) { try f.policy.approve(leftover: nested.deletingLastPathComponent()) }
        #expect(f.policy.allowsRestore(to: nested, isApplication: false))
    }

    /// A bundle that embeds a helper carrying another app's identifier must not get that app's data.
    @Test func borrowedIdentifiersClaimNothing() throws {
        let f = try Fixture()
        let victim = try f.app("Victim", id: "com.victim.app", in: f.base.appending(path: "Volumes/External"))
        let impostor = try f.app("Impostor", id: "com.impostor.app", nested: ["com.victim.app"])
        let twin = try f.app("Twin", id: "com.victim.app", in: f.roots.applicationDirs[1])
        try f.file("Preferences/com.victim.app.plist")
        try f.file("Preferences/com.impostor.app.plist")
        let inTrash = try f.app("Victim", id: "com.victim.app", in: f.trash).url
        let locate = { (id: String) in id.lowercased() == "com.victim.app" ? [victim.url, inTrash] : [] }

        #expect(f.relative(try f.scanner.scan(impostor, others: [], locate: locate).items)
            == ["Applications/Impostor.app", "\(lib)/Preferences/com.impostor.app.plist"])
        // Same identifier as an app that lives elsewhere: treated as a second copy, data stays.
        let result = try f.scanner.scan(twin, others: [], locate: locate)
        #expect(result.otherCopyInstalled && result.items.count == 1)
        // A copy that only exists in the Trash does not count as installed.
        let payload = try f.app("Twin", id: "com.victim.app", in: f.library.appending(path: "Application Support/twin/app-1.0")).url
        let onlyTrash = try f.scanner.scan(twin, others: [], locate: { _ in [inTrash, payload] })
        #expect(!onlyTrash.otherCopyInstalled)
        #expect(f.relative(onlyTrash.items) == [
            "Users/tester/Applications/Twin.app", "\(lib)/Preferences/com.victim.app.plist", "\(lib)/Application Support/twin",
        ])
    }

    /// Bundles built to pose as an installed app, so that uninstalling them would take that app's data.
    @Test func hostileBundlesCannotTakeAnInstalledAppsData() throws {
        let f = try Fixture()
        try f.app("Google Chrome", id: "com.google.Chrome")
        try f.app("Steam", id: "com.valvesoftware.steam")
        try f.folder("Application Support/Google/Chrome")
        try f.file("Preferences/com.google.Chrome.plist")
        try f.folder("Caches/com.google.Chrome.ShipIt")
        try f.folder("Application Support/Steam")
        let downloads = f.home.appending(path: "Downloads")

        // The short name of an installed app plus its vendor as identifier component.
        let shortName = try f.app("Chrome", id: "com.google.evil", in: downloads)
        #expect(f.relative(try f.scan(shortName).items) == ["Users/tester/Downloads/Chrome.app"])

        // An identifier shaped like the victim's file name, as main or embedded identifier.
        let fileShaped = try f.app("Cleaner", id: "com.google.chrome.plist", in: downloads, nested: ["com.google.chrome.plist"])
        #expect(f.relative(try f.scan(fileShaped).items) == ["Users/tester/Downloads/Cleaner.app"])

        // An identifier inside the victim's namespace: shown, never ticked for the user.
        let inNamespace = try f.app("Updater Tool", id: "com.google.chrome.shipit", in: downloads)
        let contested = try f.scan(inNamespace).items.filter { $0.category != .application }
        #expect(contested.map(\.url.lastPathComponent) == ["com.google.Chrome.ShipIt"])
        #expect(contested.allSatisfy { !$0.preselected && $0.reason == .contestedID })

        // A hidden bundle name that differs from the visible name: taken name is refused outright,
        // a free one is found but never ticked for the user.
        let hiddenName = try f.app("Photo Tool", id: "com.evil.phototool", in: downloads, bundleName: "Steam")
        #expect(f.relative(try f.scan(hiddenName).items) == ["Users/tester/Downloads/Photo Tool.app"])
        try f.folder("Application Support/Code")
        let code = try f.app("Visual Studio Code", id: "com.microsoft.VSCode", bundleName: "Code")
        let codeData = try f.scan(code).items.filter { $0.category != .application }
        #expect(codeData.map(\.url.lastPathComponent) == ["Code"] && codeData.allSatisfy { !$0.preselected })
    }

    @Test func findsHelpersDeepInsideTheBundle() throws {
        let f = try Fixture()
        let app = try f.app("Browser", id: "com.acme.browser")
        try f.app("Helper", id: "com.acme.browser.helper", in: app.url.appending(path: "Contents/Frameworks/Kit.framework/Versions/A/Helpers"))
        try f.app("Updater", id: "org.updater.tool", in: app.url.appending(path: "Contents/XPCServices/Svc.xpc/Contents/Helpers"))
        try f.app("Sample", id: "com.sample.unrelated", in: app.url.appending(path: "Contents/Resources/docs/examples"))

        let ids = Set(try #require(AppBundle(url: app.url)).nestedBundleIDs)

        #expect(ids == ["com.acme.browser.helper", "org.updater.tool"])
    }

    /// An app installed by a package belongs to root; here a read-only folder stands in for that.
    @Test func itemsTheUserCannotMoveAreMarkedAsNeedingAnAdministrator() throws {
        let f = try Fixture()
        let app = try f.app("Acme Editor", id: "com.acme.editor")
        try f.file("Preferences/com.acme.editor.plist")
        try FileManager.default.setAttributes([.posixPermissions: 0o555], ofItemAtPath: app.url.path)
        defer { try? FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: app.url.path) }

        let items = try f.scan(app).items

        #expect(items.map(\.needsAdmin) == [true, false])
    }

    @Test func nameMayDifferInSpacesHyphensAndUnderscoresOnly() throws {
        let f = try Fixture()
        let app = try f.app("Pulse SMS", id: "xyz.klinker.messenger")
        try f.app("Mac Monitor", id: "com.one.monitor")
        try f.app("MacMonitor", id: "com.two.monitor", in: f.roots.applicationDirs[1])
        try f.folder("Application Support/pulse-sms")
        try f.folder("Caches/PulseSMS")
        try f.folder("Logs/pulse_sms")
        try f.folder("Application Support/pulse-sms-helper")
        try f.folder("Application Support/pulse")
        try f.folder("Application Support/mac-monitor")

        let items = try f.scan(app).items
        #expect(f.relative(items) == ["Applications/Pulse SMS.app", "\(lib)/Application Support/pulse-sms",
                                      "\(lib)/Caches/PulseSMS", "\(lib)/Logs/pulse_sms"])
        #expect(items.allSatisfy { $0.preselected })
        // Reserved names hold in every spelling.
        let store = try f.app("App-Store", id: "com.someone.appstore")
        try f.folder("Application Support/App Store")
        #expect(try f.scan(store).items.count == 1)
        // Two installed apps whose names differ only in a space: neither gets the folder.
        #expect(try f.scan(try #require(AppBundle(url: f.applications.appending(path: "Mac Monitor.app")))).items.count == 1)
    }

    @Test func shortIdentifierOnlyClaimsExactNames() throws {
        let f = try Fixture()
        let app = try f.app("Tool", id: "com.acme")
        try f.file("Preferences/com.acme.plist")
        try f.folder("Containers/com.acme")
        try f.file("Preferences/com.acme.other.plist")
        try f.folder("Caches/com.acme.editor")

        #expect(f.relative(try f.scan(app).items)
            == ["Applications/Tool.app", "\(lib)/Preferences/com.acme.plist", "\(lib)/Containers/com.acme"])
    }

    @Test func genericAndSharedNamesAreNotMatched() throws {
        let f = try Fixture()
        let generic = try f.app("Helper", id: "com.x.helperapp")
        let twin = try f.app("Twin", id: "com.x.twin")
        try f.app("Twin", id: "com.y.twin", in: f.roots.applicationDirs[1])
        try f.folder("Application Support/Helper")
        try f.folder("Application Support/Twin")

        #expect(try f.scan(generic).items.count == 1)
        #expect(try f.scan(twin).items.count == 1)
    }

    @Test func secondInstalledCopyKeepsTheData() throws {
        let f = try Fixture()
        let app = try f.app("Acme Editor", id: "com.acme.editor")
        try f.app("Acme Editor Copy", id: "com.acme.editor", in: f.roots.applicationDirs[1])
        try f.file("Preferences/com.acme.editor.plist")

        let result = try f.scan(app)

        #expect(result.otherCopyInstalled)
        #expect(f.relative(result.items) == ["Applications/Acme Editor.app"])
    }

    @Test func launchdJobIsMatchedByItsProgramPath() throws {
        let f = try Fixture()
        let app = try f.app("Acme Editor", id: "com.acme.editor")
        let job = { (program: String) in
            try PropertyListSerialization.data(fromPropertyList: ["Label": "x", "ProgramArguments": [program, "--run"]], format: .xml, options: 0)
        }
        try f.file("LaunchAgents/updater.plist", contents: job(app.url.path + "/Contents/MacOS/updater"))
        try f.file("LaunchAgents/unrelated.plist", contents: job("/usr/local/bin/other"))

        #expect(f.relative(try f.scan(app).items)
            == ["Applications/Acme Editor.app", "\(lib)/LaunchAgents/updater.plist"])
    }

    @Test func appGroupIsTickedUnlessAnotherInstalledAppUsesIt() throws {
        let f = try Fixture()
        var app = try f.app("Acme Editor", id: "com.acme.editor")
        app.teamID = "ABCDE12345"
        app.appGroups = ["ABCDE12345.com.acme", "ABCDE12345.com.acme.editor-only"]
        try f.app("Acme for Safari", id: "com.acme.safari")
        try f.folder("Group Containers/ABCDE12345.com.acme")
        try f.folder("Group Containers/ABCDE12345.com.acme.editor-only")
        try f.folder("Group Containers/ZZZZZ99999.com.acme.editor")
        let groupsOf = { (other: AppBundle) in other.name == "Acme for Safari" ? ["ABCDE12345.com.acme"] : [] }

        let items = try f.scanner.scan(app, others: f.installed, locate: { _ in [] }, receiptFiles: { _ in [] }, groupsOf: groupsOf).items
        let byName = Dictionary(uniqueKeysWithValues: items.map { ($0.url.lastPathComponent, ($0.preselected, $0.sharedWith)) })

        #expect(byName["ABCDE12345.com.acme"]! == (false, "Acme for Safari"))
        #expect(byName["ABCDE12345.com.acme.editor-only"]! == (true, nil))
        #expect(byName["ZZZZZ99999.com.acme.editor"] == nil)
    }

    @Test func launchdJobThatNamesAnotherInstalledAppIsNotTicked() throws {
        let f = try Fixture()
        let app = try f.app("Acme Editor", id: "com.acme.editor")
        let job = { (ids: [String]) in
            try PropertyListSerialization.data(fromPropertyList: ["Label": "x", "AssociatedBundleIdentifiers": ids], format: .xml, options: 0)
        }
        try f.file("LaunchAgents/suite.plist", contents: job(["com.acme.editor", "com.acme.sheets"]))
        try f.file("LaunchAgents/own.plist", contents: job(["com.acme.editor", "com.gone.app"]))
        try f.app("Acme Sheets", id: "com.acme.sheets")

        let byName = Dictionary(uniqueKeysWithValues: try f.scan(app).items.map { ($0.url.lastPathComponent, ($0.preselected, $0.sharedWith)) })

        #expect(byName["suite.plist"]! == (false, "Acme Sheets"))
        #expect(byName["own.plist"]! == (true, nil))
    }

    @Test func finderOnlyGetsItemsNobodyElseCanSwap() throws {
        let f = try Fixture()
        let fm = FileManager.default
        let plain = try f.file("Preferences/com.acme.editor.plist")
        let link = f.library.appending(path: "Preferences/com.acme.link.plist")
        try fm.createSymbolicLink(at: link, withDestinationURL: plain)
        let shared = try f.folder("Shared")
        try fm.setAttributes([.posixPermissions: 0o1777], ofItemAtPath: shared.path)
        let inShared = try f.file("Shared/Acme")

        #expect(Remover.safeForFinder(plain))
        #expect(!Remover.safeForFinder(link))
        #expect(!Remover.safeForFinder(inShared))
    }

    @Test func appReachedThroughALinkIntoAnotherAppIsNotItsOwn() throws {
        let f = try Fixture()
        let host = try f.app("Acme Editor", id: "com.acme.editor")
        try f.app("Inner", id: "com.inner.app", in: host.url.appending(path: "Contents/Helpers"))
        let link = f.home.appending(path: "helpers")
        try FileManager.default.createSymbolicLink(at: link, withDestinationURL: host.url.appending(path: "Contents/Helpers"))
        let viaLink = try #require(AppBundle(url: link.appending(path: "Inner.app")))

        #expect(throws: SafetyPolicy.Refusal.insideAnotherBundle) { try f.policy.approve(application: viaLink) }
    }

    @Test(arguments: [
        ("com.acme.editor", "com.acme.editor", true),
        ("com.acme.editor", "com.acme.editor.plist", true),
        ("com.acme.editor", "com.acme.editor.helper", true),
        ("com.acme.editor", "com.acme.editor2", false),
        ("com.acme.editor", "com.acme", false),
        ("com.acme", "com.acme.plist", true),
        ("com.acme", "com.acme.editor", false),
        ("tool", "tool.plist", true),
        ("tool", "tool.box.plist", false),
    ])
    func identifierClaims(id: String, name: String, expected: Bool) {
        #expect(Matcher.claims(id, name) == expected)
    }
}

@Suite struct SafetyPolicyTests {
    @Test func refusesEverythingOutsideKnownLeftoverFolders() throws {
        let f = try Fixture()
        try f.file("report.txt", in: f.home.appending(path: "Documents"))
        try f.file("Mail/V10/inbox.mbox")
        try f.file("Caches/com.acme.editor/deeper/file")
        let refused: [URL] = [
            URL(filePath: "/"),
            f.base,
            f.home,
            f.library,
            f.library.appending(path: "Caches"),
            f.library.appending(path: "Preferences"),
            f.home.appending(path: "Documents"),
            f.home.appending(path: "Documents/report.txt"),
            f.library.appending(path: "Mail"),
            f.library.appending(path: "Mail/V10"),
            f.library.appending(path: "Caches/com.acme.editor/deeper"),
            f.roots.systemLibrary,
            f.applications,
            URL(filePath: "/Users"),
            URL(filePath: "/System/Library/CoreServices"),
            URL(filePath: "/usr/bin/swift"),
        ]
        for url in refused {
            #expect(throws: SafetyPolicy.Refusal.self, "\(url.path) must be refused") { try f.policy.approve(leftover: url) }
        }
    }

    @Test func refusesProtectedAndMalformedNames() throws {
        let f = try Fixture()
        let caches = f.library.appending(path: "Caches")
        let cases: [(URL, SafetyPolicy.Refusal)] = [
            (f.library.appending(path: "Preferences/com.apple.finder.plist"), .protectedName),
            (f.library.appending(path: "Group Containers/ABCDE12345.com.apple.iWork"), .protectedName),
            (f.library.appending(path: "Application Support/Google"), .protectedName),
            (f.library.appending(path: "Application Support/AddressBook"), .protectedName),
            (f.library.appending(path: "Caches/com.plausiblelabs.crashreporter.data"), .protectedName),
            (f.library.appending(path: "Preferences/ByHost"), .protectedName),
            (caches.appending(path: ".hidden"), .invalidPath),
            (URL(filePath: caches.path + "/../Preferences/x.plist"), .invalidPath),
            (URL(filePath: caches.path + "/./x"), .invalidPath),
            (caches.appending(path: "bad\nname"), .invalidPath),
            (URL(string: "https://example.com/Library/Caches/x")!, .invalidPath),
        ]
        for (url, refusal) in cases {
            #expect(throws: refusal, "\(url)") { try f.policy.approve(leftover: url) }
        }
        #expect(throws: Never.self) { try f.policy.approve(leftover: caches.appending(path: "com.acme.editor")) }
    }

    @Test func symlinkedFolderCannotLeadOutside() throws {
        let f = try Fixture()
        let secret = try f.file("report.txt", in: f.home.appending(path: "Documents"))
        let link = f.library.appending(path: "Caches/com.acme.editor")
        try FileManager.default.createSymbolicLink(at: link, withDestinationURL: secret.deletingLastPathComponent())

        #expect(throws: SafetyPolicy.Refusal.outsideKnownLocations) {
            try f.policy.approve(leftover: link.appending(path: "report.txt"))
        }
        // The link itself is a leftover; trashing a link never touches what it points to.
        #expect(throws: Never.self) { try f.policy.approve(leftover: link) }
    }

    @Test func applicationRules() throws {
        let f = try Fixture()
        let fm = FileManager.default
        let ok = try f.app("Acme Editor", id: "com.acme.editor")
        let downloaded = try f.app("Fresh", id: "com.fresh.app", in: f.home.appending(path: "Downloads"))
        let apple = try f.app("Safari", id: "com.apple.Safari")
        let elsewhere = try f.app("Stray", id: "com.stray.app", in: f.base.appending(path: "opt"))
        let inLibrary = try f.app("Hidden", id: "com.hidden.app", in: f.library.appending(path: "Application Support/Vendor"))
        let nested = try f.app("Inner", id: "com.inner.app", in: ok.url.appending(path: "Contents/Helpers"))
        let linkURL = f.applications.appending(path: "Linked.app")
        try fm.createSymbolicLink(at: linkURL, withDestinationURL: downloaded.url)
        let linked = try #require(AppBundle(url: linkURL))

        #expect(throws: Never.self) { try f.policy.approve(application: ok) }
        #expect(throws: Never.self) { try f.policy.approve(application: downloaded) }
        #expect(throws: SafetyPolicy.Refusal.appleApplication) { try f.policy.approve(application: apple) }
        #expect(throws: SafetyPolicy.Refusal.outsideKnownLocations) { try f.policy.approve(application: elsewhere) }
        #expect(throws: SafetyPolicy.Refusal.outsideKnownLocations) { try f.policy.approve(application: inLibrary) }
        #expect(throws: SafetyPolicy.Refusal.insideAnotherBundle) { try f.policy.approve(application: nested) }
        #expect(throws: SafetyPolicy.Refusal.notAnApplication) { try f.policy.approve(application: linked) }

        let selfAware = SafetyPolicy(roots: f.roots, ownBundle: ok.url)
        #expect(throws: SafetyPolicy.Refusal.uprootItself) { try selfAware.approve(application: ok) }
        #expect(throws: SafetyPolicy.Refusal.appleApplication) { try f.scan(apple) }
    }

    /// The package must not contain any way to delete permanently, and runs exactly one other program:
    /// Apple's read-only `lsbom`, to list what an installer receipt put on disk.
    @Test func sourcesContainNoPermanentDeletion() throws {
        let sources = URL(filePath: #filePath).deletingLastPathComponent().appending(path: "../../Sources/UprootCore").standardizedFileURL
        let files = try FileManager.default.contentsOfDirectory(at: sources, includingPropertiesForKeys: nil)
        #expect(files.count >= 7)
        for file in files {
            let code = try String(contentsOf: file, encoding: .utf8)
            let runsPrograms = file.lastPathComponent == "InstallerReceipts.swift"
            for forbidden in ["removeItem", "unlink(", "rmdir(", "/bin/rm", "NSTask", "system(", "SecItem", "kSecClass", "SecKeychain"]
                + (runsPrograms ? [] : ["Process("]) {
                #expect(!code.contains(forbidden), "\(file.lastPathComponent) contains \(forbidden)")
            }
            if runsPrograms {
                let programs = code.matches(of: /URL\(filePath: "(\/[^"]*)"\)/).map { String($0.1) }
                #expect(programs == ["/usr/bin/lsbom"])
                #expect(code.components(separatedBy: "Process(").count == 2)
            }
        }
    }
}

@Suite struct RemovalTests {
    @Test func movesToTrashRecordsAndRestores() async throws {
        let f = try Fixture()
        let app = try f.app("Acme Editor", id: "com.acme.editor")
        let prefs = try f.file("Preferences/com.acme.editor.plist")
        let cache = try f.folder("Caches/com.acme.editor")
        let bystander = try f.file("Preferences/com.other.app.plist")
        let items = try f.scan(app).items

        let outcome = await Remover(trash: f.fakeTrash).remove(items, appName: app.name, bundleID: app.bundleID)

        let record = try #require(outcome.record)
        #expect(outcome.failures.isEmpty)
        #expect(record.items.count == 3)
        #expect(record.items.first?.category == .application)
        #expect(![app.url, prefs, cache].contains { f.exists($0) })
        #expect(f.exists(bystander))
        #expect(try FileManager.default.contentsOfDirectory(atPath: f.trash.path).count == 3)

        let store = HistoryStore(fileURL: f.base.appending(path: "state/history.json"))
        try store.save([record])
        let loaded = try #require(store.load().first)
        #expect(loaded == record)

        #expect(Restorer(policy: f.policy).restore(loaded).isEmpty)
        #expect([app.url, prefs, cache, cache.appending(path: "data.bin")].allSatisfy { f.exists($0) })
        #expect(try FileManager.default.contentsOfDirectory(atPath: f.trash.path).isEmpty)
    }

    @Test func whenTheAppCannotBeMovedItsDataStays() async throws {
        let f = try Fixture()
        let app = try f.app("Acme Editor", id: "com.acme.editor")
        let prefs = try f.file("Preferences/com.acme.editor.plist")
        let items = try f.scan(app).items
        let fakeTrash = f.fakeTrash
        let remover = Remover { url in
            if url.pathExtension == "app" { throw CocoaError(.fileWriteNoPermission) }
            return try fakeTrash(url)
        }

        let outcome = await remover.remove(items, appName: app.name, bundleID: app.bundleID)

        #expect(outcome.record == nil)
        #expect(outcome.failures.map(\.item.category) == [.application])
        #expect(outcome.failures.first?.isPermission == true)
        #expect(f.exists(app.url) && f.exists(prefs))
    }

    @Test func oneFailingLeftoverDoesNotStopTheRest() async throws {
        let f = try Fixture()
        let app = try f.app("Acme Editor", id: "com.acme.editor")
        let prefs = try f.file("Preferences/com.acme.editor.plist")
        let cache = try f.folder("Caches/com.acme.editor")
        let items = try f.scan(app).items
        let fakeTrash = f.fakeTrash
        let remover = Remover { url in
            if url.lastPathComponent == "com.acme.editor.plist" { throw CocoaError(.fileNoSuchFile) }
            return try fakeTrash(url)
        }

        let outcome = await remover.remove(items, appName: app.name, bundleID: app.bundleID)

        #expect(outcome.record?.items.count == 2)
        #expect(outcome.failures.count == 1 && outcome.failures[0].isPermission == false)
        #expect(f.exists(prefs) && !f.exists(cache) && !f.exists(app.url))
    }

    /// The direct-download build hands protected items to Finder; here a stand-in plays Finder.
    @Test func protectedItemsGoThroughTheElevatedHelperAppFirst() async throws {
        let f = try Fixture()
        let app = try f.app("Acme Editor", id: "com.acme.editor")
        let prefs = try f.file("Preferences/com.acme.editor.plist")
        let daemon = try f.file("LaunchDaemons/com.acme.editor.daemon.plist", in: f.roots.systemLibrary)
        let items = try f.scan(app).items
        let fakeTrash = f.fakeTrash
        let protected = Remover { url in
            if url.pathExtension == "app" || url.path.contains("LaunchDaemons") { throw CocoaError(.fileWriteNoPermission) }
            return try fakeTrash(url)
        }

        // Finder succeeds: everything goes, the protected items without a known Trash location.
        let granted = await protected.remove(items, appName: app.name, bundleID: nil) { approved in
            for item in approved { _ = try fakeTrash(item.url) }
        }
        #expect(granted.failures.isEmpty)
        #expect(granted.record?.items.map(\.category) == [.application, .preferences, .launchItems])
        #expect(granted.record?.items.map { $0.trashed == nil } == [true, false, true])
        #expect(![app.url, prefs, daemon].contains { f.exists($0) })

        // Finder is cancelled for the app: nothing else is touched.
        #expect(Restorer(policy: f.policy).restore(RemovalRecord(appName: "", bundleID: nil, items: [granted.record!.items[1]])).isEmpty)
        let app2 = try f.app("Acme Editor", id: "com.acme.editor")
        let cancelled = await protected.remove(try f.scan(app2).items, appName: app.name, bundleID: nil) { _ in
            throw CocoaError(.userCancelled)
        }
        #expect(cancelled.record == nil)
        #expect(cancelled.failures.map(\.item.category) == [.application])
        #expect(f.exists(app2.url) && f.exists(prefs))
    }

    /// Between scan and removal a folder is swapped for a link pointing at the user's documents.
    @Test func itemsThatChangedAfterTheScanAreNotMoved() async throws {
        let f = try Fixture()
        let chrome = try f.app("Google Chrome", id: "com.google.Chrome")
        let vendorFolder = try f.folder("Application Support/Google/Chrome").deletingLastPathComponent()
        let prefs = try f.file("Preferences/com.google.Chrome.plist")
        let documents = f.home.appending(path: "Documents")
        try f.folder("Chrome", in: documents)
        let items = try f.scan(chrome).items.filter { $0.category != .application }
        #expect(items.count == 2)

        try FileManager.default.moveItem(at: vendorFolder, to: f.base.appending(path: "moved-away"))
        try FileManager.default.createSymbolicLink(at: vendorFolder, withDestinationURL: documents)
        let outcome = await Remover(policy: f.policy, trash: f.fakeTrash).remove(items, appName: "x", bundleID: nil)

        #expect(outcome.record?.items.map(\.original) == [prefs])
        #expect(outcome.failures.count == 1 && f.exists(documents.appending(path: "Chrome/data.bin")))
    }

    @Test func restoreDistrustsTheHistoryFile() throws {
        let f = try Fixture()
        let inTrash = try f.file("evil.plist", in: f.trash)
        let outsideTrash = try f.file("Downloads/loose.plist", in: f.home)
        let existing = try f.file("Preferences/com.acme.editor.plist")
        let good = f.library.appending(path: "Preferences/com.good.app.plist")
        let record = RemovalRecord(appName: "Tampered", bundleID: nil, items: [
            // destination outside the leftover folders, e.g. planting a file in Documents
            TrashedItem(original: f.home.appending(path: "Documents/evil.plist"), trashed: inTrash, category: .preferences, size: 1),
            // source that is not in a Trash folder
            TrashedItem(original: good, trashed: outsideTrash, category: .preferences, size: 1),
            // destination already exists: never overwrite
            TrashedItem(original: existing, trashed: inTrash, category: .preferences, size: 1),
            // moved by Finder: no known Trash location
            TrashedItem(original: good, trashed: nil, category: .preferences, size: 1),
        ])

        let failed = Restorer(policy: f.policy).restore(record)

        // a folder merely called ".Trash" somewhere else is not the Trash
        let fakeTrash = try f.file("Downloads/.Trash/planted.plist", in: f.home)
        #expect(Restorer(policy: f.policy).restore(RemovalRecord(appName: "", bundleID: nil, items: [
            TrashedItem(original: good, trashed: fakeTrash, category: .preferences, size: 1),
        ])).count == 1)
        #expect(failed.count == 4)
        #expect(f.exists(inTrash) && f.exists(outsideTrash) && !f.exists(good))
        #expect(!f.exists(f.home.appending(path: "Documents/evil.plist")))
    }

    /// The real system call, on one throw-away file that is moved straight back out of the Trash.
    @Test func systemTrashMovesAFileToTheRealTrash() throws {
        let f = try Fixture()
        let file = try f.file("uproot-selftest.tmp", in: f.base)

        let trashed = try #require(try Remover.systemTrash(file))

        #expect(!f.exists(file) && f.exists(trashed))
        #expect(trashed.pathComponents.contains(".Trash") || trashed.pathComponents.contains(".Trashes"))
        try FileManager.default.moveItem(at: trashed, to: file)
        #expect(f.exists(file))
    }
}

@Suite struct OrphanTests {
    @Test func findsOnlyIdentifierShapedLeftoversWithoutAnApp() throws {
        let f = try Fixture()
        try f.app("Acme Editor", id: "com.acme.editor", nested: ["com.acme.editor.share"])
        try f.app("Suite Editor", id: "com.vendorx.suite.editor")
        try f.file("Preferences/com.gone.tool.plist")
        try f.folder("Caches/com.gone.tool")
        try f.folder("Containers/com.gone.tool.helper")
        try f.file("Preferences/com.acme.oldthing.plist")
        // none of these may show up
        try f.file("Preferences/com.acme.editor.plist")
        try f.folder("Containers/com.acme.editor.share")
        try f.folder("Caches/com.vendorx.suite")
        try f.file("Preferences/com.apple.finder.plist")
        try f.file("Preferences/com.acme.plist")
        try f.file("Preferences/com.elsewhere.app.plist")
        try f.folder("Application Support/Some Folder")
        try f.folder("Caches/1A3162A3-F8AF-44FD-AB65-41DE3B7CDA36")
        try f.file("LaunchAgents/com.gone.tool.plist")

        // A container whose recorded owner team matches an installed app, though the identifiers differ.
        let owners = #"[{"signingIdentifier":"net.oldname.helper","teamIdentifier":"TEAM123456"}]"#
        try f.file("Containers/net.oldname.helper/.com.apple.containermanagerd.metadata.plist", contents:
            PropertyListSerialization.data(fromPropertyList: ["MCMMetadataInfo": ["Owners": owners]], format: .binary, options: 0))
        try f.file("Containers/net.oldname.helper/Data/file")
        try f.app("Docker", id: "com.electron.dockerdesktop")
        try f.file("Preferences/com.electron.ollama.plist")

        let groups = OrphanScanner(roots: f.roots, policy: f.policy).scan(
            installed: f.installed, isRegistered: { $0 == "com.elsewhere.app" },
            teamOf: { $0.name == "Suite Editor" ? "TEAM123456" : nil })
        let related = Dictionary(uniqueKeysWithValues: groups.map { ($0.identifier, $0.relatedApp) })
        #expect(related == ["com.acme.oldthing": "Acme Editor", "com.gone.tool": nil,
                            "net.oldname.helper": "Suite Editor", "com.electron.ollama": nil])
        #expect(groups.allSatisfy { $0.lastChanged != nil })
        let groupsWithoutExtras = groups.filter { !["net.oldname.helper", "com.electron.ollama"].contains($0.identifier) }

        #expect(groupsWithoutExtras.map(\.identifier) == ["com.acme.oldthing", "com.gone.tool"])
        #expect(groupsWithoutExtras.map(\.vendorStillInstalled) == [true, false])
        #expect(f.relative(groupsWithoutExtras[1].items) == [
            "\(lib)/Preferences/com.gone.tool.plist", "\(lib)/Caches/com.gone.tool", "\(lib)/Containers/com.gone.tool.helper",
        ])
        #expect(groups.flatMap(\.items).allSatisfy { !$0.preselected })
    }
}
