import SwiftUI

@main
struct UprootApp: App {
    @NSApplicationDelegateAdaptor private var delegate: AppDelegate
    @State private var model = AppModel()

    var body: some Scene {
        Window("Uproot", id: "main") {
            ContentView()
                .environment(model)
                .frame(minWidth: 940, minHeight: 560)
                .onAppear { delegate.deliver = { model.open($0) } }
        }
        .defaultSize(width: 1120, height: 700)
        .commands {
            CommandGroup(replacing: .newItem) {
                Button("Reload Apps") { Task { await model.loadApps() } }
                    .keyboardShortcut("r")
            }
            CommandGroup(before: .toolbar) {
                Button("Apps") { model.section = .apps }.keyboardShortcut("1")
                Button("Leftovers") { model.section = .orphans }.keyboardShortcut("2")
                Button("History") { model.section = .history }.keyboardShortcut("3")
                Divider()
            }
        }
    }
}

/// Receives apps dropped on the Dock icon.
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var pending: [URL] = []
    var deliver: (([URL]) -> Void)? {
        didSet {
            if !pending.isEmpty { deliver?(pending) }
            pending = []
        }
    }

    func application(_ application: NSApplication, open urls: [URL]) {
        if let deliver { deliver(urls) } else { pending = urls }
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }
}

struct ContentView: View {
    @Environment(AppModel.self) private var model
    @State private var isDropTarget = false

    var body: some View {
        NavigationSplitView {
            Group {
                switch model.section {
                case .apps: AppListView()
                case .orphans: OrphanListView()
                case .history: HistoryListView()
                }
            }
            .navigationSplitViewColumnWidth(min: 260, ideal: 300, max: 460)
            // The sidebar is the list itself; hiding it would leave nothing to choose from.
            .toolbar(removing: .sidebarToggle)
        } detail: {
            if !model.access.isComplete {
                AccessView()
            } else if Variant.lacksFullDiskAccess && !model.skippedFullDiskAccess {
                FullDiskAccessView()
            } else {
                switch model.section {
                case .apps: AppDetailView()
                case .orphans: OrphanDetailView()
                case .history: HistoryDetailView()
                }
            }
        }
        .toolbar {
            ToolbarItem(placement: .principal) {
                @Bindable var model = model
                Picker("Section", selection: $model.section) {
                    Text("Apps").tag(SidebarSection.apps)
                    Text("Leftovers").tag(SidebarSection.orphans)
                    Text("History").tag(SidebarSection.history)
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .fixedSize()
            }
        }
        .dropDestination(for: URL.self) { urls, _ in
            model.open(urls)
        } isTargeted: {
            isDropTarget = $0
        }
        .overlay {
            if isDropTarget {
                RoundedRectangle(cornerRadius: 14)
                    .strokeBorder(.tint, style: StrokeStyle(lineWidth: 3, dash: [10, 6]))
                    .padding(6)
                    .allowsHitTesting(false)
            }
        }
        .task {
            await model.loadApps()
            #if DEBUG
            // Debug-only: `--select <App.app>` opens on that app, so the window can be inspected. Scans, never removes.
            if let index = CommandLine.arguments.firstIndex(of: "--select"), CommandLine.arguments.indices.contains(index + 1) {
                model.open([URL(filePath: CommandLine.arguments[index + 1])])
            }
            // Debug-only: `--axdump <file>` writes what VoiceOver would find in the window after a few seconds.
            if let index = CommandLine.arguments.firstIndex(of: "--axdump"), CommandLine.arguments.indices.contains(index + 1) {
                try? await Task.sleep(for: .seconds(6))
                // `--axpress <title>` clicks that control first, as many times as it is given.
                for (position, argument) in CommandLine.arguments.enumerated() where argument == "--axpress"
                    && CommandLine.arguments.indices.contains(position + 1) {
                    Snapshot.press(CommandLine.arguments[position + 1])
                    try? await Task.sleep(for: .seconds(1))
                }
                Snapshot.dumpAccessibility(to: URL(filePath: CommandLine.arguments[index + 1]))
                NSApp.terminate(nil)
            }
            await Snapshot.runEndToEndIfRequested(model)
            await Snapshot.runIfRequested(model)
            #endif
        }
    }
}

#if DEBUG
import UprootCore

/// Debug-only: `Uproot --snapshot <folder> --app <App.app>` renders the main views to PNG files and quits.
/// Lets the interface be checked without anyone at the screen. It only scans; it never removes.
enum Snapshot {
    static func runIfRequested(_ model: AppModel) async {
        let arguments = CommandLine.arguments
        guard let index = arguments.firstIndex(of: "--snapshot"), arguments.indices.contains(index + 1) else { return }
        let folder = URL(filePath: arguments[index + 1])
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { NSApp.terminate(nil) }
        trashSelfTest(in: folder)

        render("1-app-list", to: folder, VStack(alignment: .leading, spacing: 6) {
            ForEach(model.visibleApps.prefix(12)) { AppRow(app: $0, info: model.appInfo[$0.url]) }
        }.frame(width: 300))

        guard let appIndex = arguments.firstIndex(of: "--app"), arguments.indices.contains(appIndex + 1),
              model.open([URL(filePath: arguments[appIndex + 1])]), let app = model.selectedApp else { return }
        for _ in 0..<200 {
            if case .scanning = model.scan { try? await Task.sleep(for: .milliseconds(200)) } else { break }
        }
        guard case .found(let result) = model.scan else { return }
        let selected = result.items.filter { model.checked.contains($0.url) }
        render("2-app-detail", to: folder, VStack(alignment: .leading, spacing: 8) {
            AppHeader(app: app, info: model.appInfo[app.url])
            Notice(text: "\(app.name) is open. Quit it before you remove it.", symbol: "exclamationmark.triangle.fill", tint: .orange)
            ForEach(result.items) { item in
                ItemRow(item: item, isOn: .constant(model.checked.contains(item.url)))
                Divider()
            }
            ActionBar(count: selected.count, size: selected.reduce(0) { $0 + $1.size }) {}
        }.frame(width: 780))

        let record = RemovalRecord(appName: app.name, bundleID: app.bundleID, items: result.items.map {
            TrashedItem(original: $0.url, trashed: nil, category: $0.category, size: $0.size)
        })
        let failure = RemovalFailure(item: result.items[0], message: "You don’t have permission to move it.", isPermission: true)
        render("3-outcome", to: folder,
               OutcomeView(name: app.name, outcome: RemovalOutcome(record: record, failures: [failure])).frame(width: 780, height: 560))
        render("4-access", to: folder, AccessView().frame(width: 780, height: 520))
    }

    /// Trashes one throw-away file of our own and moves it back, to learn what the sandbox allows.
    private static func trashSelfTest(in folder: URL) {
        var log: [String] = ["sandboxed: \(Access.isSandboxed)"]
        let file = folder.appending(path: "selftest-\(UUID().uuidString).tmp")
        do {
            try Data("x".utf8).write(to: file)
            let trashed = try Remover.systemTrash(file)
            log.append("trashed to: \(trashed?.path ?? "nil")")
            if let trashed {
                log.append("visible in trash: \(FileManager.default.fileExists(atPath: trashed.path))")
                do { try FileManager.default.moveItem(at: trashed, to: file); log.append("moved back: yes") }
                catch { log.append("moved back: NO, \(error.localizedDescription)") }
            }
        } catch { log.append("trash failed: \(error.localizedDescription)") }
        for path in ["/Applications", Roots.realHome.path + "/Library/Preferences", "/Library/LaunchDaemons", Roots.realHome.path + "/.Trash"] {
            let count = (try? FileManager.default.contentsOfDirectory(atPath: path).count).map(String.init) ?? "denied"
            log.append("list \(path): \(count)")
        }
        try? log.joined(separator: "\n").write(to: folder.appending(path: "selftest.txt"), atomically: true, encoding: .utf8)
    }

    private static func render(_ name: String, to folder: URL, _ view: some View) {
        let renderer = ImageRenderer(content: view.padding(20).background(.background).environment(AppModel.snapshotModel))
        renderer.scale = 2
        guard let image = renderer.cgImage else { return }
        try? NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:])?
            .write(to: folder.appending(path: "\(name).png"))
    }
}

extension AppModel {
    static let snapshotModel = AppModel()
}

extension Snapshot {
    static func press(_ title: String) {
        func find(_ element: AXUIElement, _ depth: Int) -> AXUIElement? {
            var value: CFTypeRef?
            for name in [kAXTitleAttribute, kAXDescriptionAttribute] where
                AXUIElementCopyAttributeValue(element, name as CFString, &value) == .success && value as? String == title {
                return element
            }
            guard depth < 60, AXUIElementCopyAttributeValue(element, kAXChildrenAttribute as CFString, &value) == .success else { return nil }
            for child in value as? [AXUIElement] ?? [] { if let hit = find(child, depth + 1) { return hit } }
            return nil
        }
        guard let element = find(AXUIElementCreateApplication(getpid()), 0) else { print("press: not found"); return }
        var role: CFTypeRef?, actions: CFArray?
        AXUIElementCopyAttributeValue(element, kAXRoleAttribute as CFString, &role)
        AXUIElementCopyActionNames(element, &actions)
        let result = AXUIElementPerformAction(element, kAXPressAction as CFString)
        print("press: \(role as? String ?? "?") actions=\(actions as? [String] ?? []) result=\(result.rawValue)")
    }

    static func dumpAccessibility(to file: URL) {
        var lines: [String] = []
        func attribute(_ element: AXUIElement, _ name: String) -> CFTypeRef? {
            var value: CFTypeRef?
            return AXUIElementCopyAttributeValue(element, name as CFString, &value) == .success ? value : nil
        }
        func walk(_ element: AXUIElement, _ depth: Int) {
            guard depth < 60, lines.count < 4000 else { return }
            let role = attribute(element, kAXRoleAttribute) as? String ?? "?"
            let text = [kAXTitleAttribute, kAXDescriptionAttribute, kAXValueAttribute, kAXHelpAttribute]
                .compactMap { attribute(element, $0).map { "\($0)" } }.filter { !$0.isEmpty }
            lines.append(String(repeating: " ", count: depth) + ([role] + text).joined(separator: " | "))
            for child in attribute(element, kAXChildrenAttribute) as? [AXUIElement] ?? [] { walk(child, depth + 1) }
        }
        walk(AXUIElementCreateApplication(getpid()), 0)
        try? lines.joined(separator: "\n").write(to: file, atomically: true, encoding: .utf8)
    }
}

extension Roots {
    /// A pretend Mac under `base`, laid out like the one the unit tests use.
    static func fake(_ base: URL) -> Roots {
        let home = base.appending(path: "Users/tester")
        return Roots(home: home, systemLibrary: base.appending(path: "Library"),
                     applicationDirs: [base.appending(path: "Applications"), home.appending(path: "Applications")],
                     receipts: base.appending(path: "private/var/db/receipts"),
                     // The app really trashes, so items land in the real Trash even for a pretend Mac.
                     trash: Roots.realHome.appending(path: ".Trash"),
                     sharedFolder: base.appending(path: "Users/Shared"),
                     localBin: base.appending(path: "usr/local/bin"),
                     pathsDir: base.appending(path: "etc/paths.d"))
    }
}

extension Snapshot {
    /// `--e2e <folder>`: the whole app runs against a pretend Mac in that folder instead of the real one.
    static var fakeRoot: URL? {
        let arguments = CommandLine.arguments
        guard let index = arguments.firstIndex(of: "--e2e"), arguments.indices.contains(index + 1) else { return nil }
        return URL(filePath: arguments[index + 1])
    }

    /// Scans, uninstalls and restores the one app in the pretend Mac, and writes what happened to e2e.log.
    static func runEndToEndIfRequested(_ model: AppModel) async {
        guard let base = fakeRoot else { return }
        defer { NSApp.terminate(nil) }
        var log: [String] = ["sandboxed: \(Access.isSandboxed)", "apps: \(model.apps.map(\.name))"]
        defer { try? log.joined(separator: "\n").write(to: base.appending(path: "e2e.log"), atomically: true, encoding: .utf8) }
        let exists = { (url: URL) in FileManager.default.fileExists(atPath: url.path) }

        // `--thorough` also exercises the thorough search; the user's own setting is put back afterwards.
        let thorough = CommandLine.arguments.contains("--thorough")
        let previous = model.thoroughSearch
        model.thoroughSearch = thorough
        defer { model.thoroughSearch = previous }
        log.append("thorough: \(thorough)")
        guard let app = model.apps.first, model.open([app.url]) else { log.append("FAIL: no app"); return }
        for _ in 0..<100 {
            if case .scanning = model.scan { try? await Task.sleep(for: .milliseconds(100)) } else { break }
        }
        guard case .found(let result) = model.scan else { log.append("FAIL: scan state \(model.scan)"); return }
        let found = result.items.map(\.url)
        log.append("found \(found.count): " + found.map(\.lastPathComponent).joined(separator: ", "))
        log.append("ticked by default: \(model.checked.count)")
        if thorough { model.checked = Set(found) }      // what a thorough search finds is never ticked for the user

        await model.uninstall()
        guard case .removed(let outcome) = model.scan else { log.append("FAIL: not removed, state \(model.scan)"); return }
        log.append("trashed: \(outcome.record?.items.count ?? 0), failures: \(outcome.failures.map { $0.item.url.lastPathComponent + ": " + $0.message })")
        log.append("still on disk after uninstall: \(found.filter(exists).count)")
        log.append("apps after uninstall: \(model.apps.map(\.name))")
        log.append("history entries: \(model.history.count)")

        guard let record = outcome.record else { return }
        await model.restore(record)
        log.append("back on disk after restore: \(found.filter(exists).count) of \(found.count)")
        log.append("history entries after restore: \(model.history.count)")
        log.append("apps after restore: \(model.apps.map(\.name))")
    }
}
#endif
