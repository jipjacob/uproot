import AppKit
import Observation
import os
import UprootCore

enum SidebarSection: Hashable { case apps, orphans, history }

enum AppSort: String, CaseIterable { case name, size, lastUsed }

enum OrphanSort: String, CaseIterable { case name, size, oldest }

enum ScanState {
    case idle
    case scanning
    case refused(SafetyPolicy.Refusal)
    case found(ScanResult)
    case removed(RemovalOutcome)
}

nonisolated struct AppInfo: Sendable {
    let size: Int64
    let lastUsed: Date?

    static func measure(_ url: URL) -> AppInfo {
        let item = MDItemCreateWithURL(nil, url as CFURL)
        let lastUsed = item.flatMap { MDItemCopyAttribute($0, kMDItemLastUsedDate) } as? Date
        return AppInfo(size: DiskUsage.size(of: url), lastUsed: lastUsed)
    }
}

@Observable final class AppModel {
    let roots: Roots
    let access = Access()
    private let historyStore: HistoryStore

    var section: SidebarSection = .apps

    // Apps
    private(set) var allApps: [AppBundle] = []
    private(set) var apps: [AppBundle] = []
    private(set) var appInfo: [URL: AppInfo] = [:]
    private(set) var isLoadingApps = false
    var search = ""
    var sort: AppSort = .name
    private(set) var selectedApp: AppBundle?
    private(set) var scan: ScanState = .idle
    var checked: Set<URL> = []
    private(set) var isWorking = false
    /// Also look outside the usual Library folders. Off unless the user switches it on; rescans when changed.
    var thoroughSearch = UserDefaults.standard.bool(forKey: "thoroughSearch") {
        didSet {
            UserDefaults.standard.set(thoroughSearch, forKey: "thoroughSearch")
            if oldValue != thoroughSearch, let app = selectedApp, case .found = scan { select(app) }
        }
    }
    /// What the removed app left that Uproot cannot remove; shown again after the removal.
    private(set) var removedHints: [Hint] = []
    /// The user chose "Not Now" on the Full Disk Access request; from then on it is only mentioned where it matters.
    var skippedFullDiskAccess = UserDefaults.standard.bool(forKey: "skippedFullDiskAccess") {
        didSet { UserDefaults.standard.set(skippedFullDiskAccess, forKey: "skippedFullDiskAccess") }
    }
    /// Bumped when any app launches or quits, so views re-check whether the selected app is open.
    private(set) var runningRevision = 0

    // Leftovers without an app
    private(set) var orphans: [OrphanGroup]?
    private(set) var isScanningOrphans = false
    var selectedOrphan: OrphanGroup.ID?
    var orphanSort: OrphanSort = .name
    var checkedOrphans: Set<URL> = []
    private(set) var orphanOutcome: RemovalOutcome?

    // History
    private(set) var history: [RemovalRecord] = []
    var selectedRecord: RemovalRecord.ID?
    private(set) var restoreFailures: [RemovalRecord.ID: Int] = [:]

    private var scanTask: Task<Void, Never>?
    private var measureTask: Task<Void, Never>?

    init() {
        #if DEBUG
        let fakeRoot = Snapshot.fakeRoot
        roots = fakeRoot.map(Roots.fake) ?? .live
        #else
        let fakeRoot: URL? = nil
        roots = .live
        #endif
        historyStore = HistoryStore(fileURL: (fakeRoot ?? URL.applicationSupportDirectory.appending(path: "Uproot"))
            .appending(path: "history.json"))
        history = historyStore.load()
        let center = NSWorkspace.shared.notificationCenter
        for name in [NSWorkspace.didLaunchApplicationNotification, NSWorkspace.didTerminateApplicationNotification] {
            center.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.runningRevision += 1 }
            }
        }
    }

    // MARK: Apps

    var visibleApps: [AppBundle] {
        let filtered = search.isEmpty ? apps : apps.filter {
            $0.name.localizedCaseInsensitiveContains(search) || ($0.bundleID?.localizedCaseInsensitiveContains(search) ?? false)
        }
        switch sort {
        case .name: return filtered
        case .size: return filtered.sorted { (appInfo[$0.url]?.size ?? 0) > (appInfo[$1.url]?.size ?? 0) }
        case .lastUsed: return filtered.sorted { (appInfo[$0.url]?.lastUsed ?? .distantPast) > (appInfo[$1.url]?.lastUsed ?? .distantPast) }
        }
    }

    func loadApps() async {
        isLoadingApps = true
        let roots = roots
        allApps = await Task.detached { AppCatalog.installedApps(in: roots) }.value
        let ownPath = Bundle.main.bundleURL.standardizedFileURL.path
        apps = allApps.filter { !$0.isApple && $0.url.standardizedFileURL.path != ownPath }
        isLoadingApps = false

        measureTask?.cancel()
        let pending = apps.map(\.url).filter { appInfo[$0] == nil }
        measureTask = Task.detached(priority: .utility) { [weak self] in
            for url in pending {
                if Task.isCancelled { return }
                let info = AppInfo.measure(url)
                await MainActor.run { self?.appInfo[url] = info }
            }
        }
    }

    func select(_ app: AppBundle?) {
        scanTask?.cancel()
        selectedApp = app
        checked = []
        guard let app else { scan = .idle; return }
        scan = .scanning
        scanTask = Task {
            // An app dropped on the Dock icon can arrive before the list is loaded; the scan needs the list
            // to know which files belong to other apps.
            if allApps.isEmpty { await loadApps() }
            let (roots, others, thorough) = (roots, allApps, thoroughSearch)
            let result: Result<ScanResult, SafetyPolicy.Refusal> = await Task.detached {
                do {
                    return .success(try LeftoverScanner(roots: roots, thorough: thorough)
                        .scan(app.withSignatureInfo(), others: others))
                }
                catch let refusal as SafetyPolicy.Refusal { return .failure(refusal) }
                catch { return .failure(.invalidPath) }
            }.value
            guard !Task.isCancelled, selectedApp?.url == app.url else { return }
            switch result {
            case .success(let found):
                scan = .found(found)
                checked = Set(found.items.filter { $0.preselected && (Variant.canUseFinder || !$0.needsAdmin) }.map(\.url))
            case .failure(let refusal):
                scan = .refused(refusal)
            }
        }
    }

    func selectApp(at url: URL?) {
        select(url.flatMap { url in apps.first { $0.url == url } })
    }

    /// Handles apps dropped on the window or the Dock icon.
    @discardableResult
    func open(_ urls: [URL]) -> Bool {
        guard let dropped = urls.lazy.compactMap({ AppBundle(url: $0.standardizedFileURL) }).first else { return false }
        section = .apps
        search = ""
        let path = dropped.url.path
        select(apps.first { $0.url.standardizedFileURL.path == path } ?? dropped)
        return true
    }

    func runningInstance(of app: AppBundle) -> NSRunningApplication? {
        _ = runningRevision
        let path = app.url.standardizedFileURL.path
        return NSWorkspace.shared.runningApplications.first { $0.bundleURL?.standardizedFileURL.path == path }
    }

    func uninstall() async {
        guard case .found(let result) = scan, let app = selectedApp, !isWorking else { return }
        let items = result.items.filter { checked.contains($0.url) }
        guard !items.isEmpty else { return }
        if items.contains(where: { $0.category == .application }), runningInstance(of: app) != nil { return }
        isWorking = true
        let outcome = await remove(items, name: app.name, bundleID: app.bundleID)
        isWorking = false
        removedHints = result.hints
        scan = .removed(outcome)
        await loadApps()
    }

    // MARK: Leftovers without an app

    var selectedOrphanGroup: OrphanGroup? { orphans?.first { $0.id == selectedOrphan } }

    func sorted(_ groups: [OrphanGroup]) -> [OrphanGroup] {
        switch orphanSort {
        case .name: groups
        case .size: groups.sorted { $0.size > $1.size }
        case .oldest: groups.sorted { ($0.lastChanged ?? .distantFuture) < ($1.lastChanged ?? .distantFuture) }
        }
    }

    func scanOrphans() async {
        isScanningOrphans = true
        orphanOutcome = nil
        if allApps.isEmpty { await loadApps() }
        let (roots, installed) = (roots, allApps)
        orphans = await Task.detached { OrphanScanner(roots: roots).scan(installed: installed) }.value
        checkedOrphans = []
        if selectedOrphanGroup == nil { selectedOrphan = nil }
        isScanningOrphans = false
    }

    func removeCheckedOrphans() async {
        guard let group = selectedOrphanGroup, !isWorking else { return }
        let items = group.items.filter { checkedOrphans.contains($0.url) }
        guard !items.isEmpty else { return }
        isWorking = true
        let outcome = await remove(items, name: group.identifier, bundleID: group.identifier)
        isWorking = false
        await scanOrphans()
        orphanOutcome = outcome
    }

    // MARK: History

    func restore(_ record: RemovalRecord) async {
        guard !isWorking else { return }
        isWorking = true
        // Thorough, so that what a thorough search removed can also go back; putting back never overwrites.
        let policy = SafetyPolicy(roots: roots, thorough: true)
        let failed = await Task.detached { Restorer(policy: policy).restore(record) }.value
        isWorking = false
        if failed.isEmpty {
            history.removeAll { $0.id == record.id }
            restoreFailures[record.id] = nil
            if selectedRecord == record.id { selectedRecord = nil }
        } else if let index = history.firstIndex(where: { $0.id == record.id }) {
            history[index].items = failed
            // Items Finder moved have no known place in the Trash; Finder puts those back, so they are not failures.
            let missing = failed.filter { $0.trashed != nil }.count
            restoreFailures[record.id] = missing == 0 ? nil : missing
        }
        try? historyStore.save(history)
        if case .removed(let outcome) = scan, outcome.record?.id == record.id, let app = selectedApp {
            select(AppBundle(url: app.url))
        }
        await loadApps()
    }

    func forget(_ record: RemovalRecord) {
        history.removeAll { $0.id == record.id }
        if selectedRecord == record.id { selectedRecord = nil }
        try? historyStore.save(history)
    }

    // MARK: Removal

    private func remove(_ items: [FoundItem], name: String, bundleID: String?) async -> RemovalOutcome {
        let outcome = await Remover(policy: SafetyPolicy(roots: roots, thorough: thoroughSearch))
            .remove(items, appName: name, bundleID: bundleID, elevated: Variant.finderTrash)
        if let record = outcome.record {
            history.insert(record, at: 0)
            try? historyStore.save(history)
        }
        // What stayed and why also goes to the log, so a failed removal can be diagnosed afterwards.
        for failure in outcome.failures {
            Logger(subsystem: "Uproot", category: "removal")
                .error("Not removed: \(failure.item.url.path, privacy: .private(mask: .hash)): \(failure.message)")
        }
        return outcome
    }
}

/// What differs between the Mac App Store build and the direct-download build.
enum Variant {
    #if DIRECT
    static let canUseFinder = true

    /// macOS only lets an app with Full Disk Access open its privacy database, and trying asks nothing
    /// of the user. The file is world-readable on paper, so it has to be opened, not just checked.
    static var lacksFullDiskAccess: Bool {
        FileHandle(forReadingAtPath: "/Library/Application Support/com.apple.TCC/TCC.db") == nil
    }

    /// Finder moves the items to the Trash, asks for an administrator password when needed,
    /// and remembers where they came from for its own "Put Back".
    /// Paths are passed as arguments, never pasted into the script text.
    static let finderTrash: Remover.Elevated? = { items in
        let script = """
        on run argv
            set theItems to {}
            repeat with p in argv
                set end of theItems to (POSIX file (p as text))
            end repeat
            tell application "Finder" to delete theItems
        end run
        """
        let process = Process()
        process.executableURL = URL(filePath: "/usr/bin/osascript")
        process.arguments = ["-e", script] + items.map(\.url.path)
        let errors = Pipe()
        process.standardError = errors
        process.standardOutput = Pipe()
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            process.terminationHandler = { finished in
                if finished.terminationStatus == 0 {
                    continuation.resume()
                } else {
                    let data = errors.fileHandleForReading.readDataToEndOfFile()
                    let message = String(data: data, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                    continuation.resume(throwing: CocoaError(.fileWriteNoPermission, userInfo: [NSLocalizedDescriptionKey: message]))
                }
            }
            do { try process.run() } catch { continuation.resume(throwing: error) }
        }
    }
    #else
    static let canUseFinder = false
    // The sandboxed build cannot tell, and does not ask for it.
    static let lacksFullDiskAccess = false
    static let finderTrash: Remover.Elevated? = nil
    #endif
}
