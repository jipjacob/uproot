import CoreServices
import Foundation

public enum MatchReason: String, Codable, Sendable {
    case application, bundleID, appName, appGroup, launchdJob, crashLog
    /// Named after this app's identifier, but an installed app with a shorter identifier claims it too.
    case contestedID
    /// A link or paths file that points into the app bundle.
    case linkIntoApp
    /// Listed in the file list of the installer package that belongs to the app.
    case installerReceipt
}

/// Things an app leaves that are not files Uproot can move; the user is told where to remove them.
public enum Hint: Sendable, Hashable {
    case vpnConfiguration
    case loginItem
}

public struct FoundItem: Sendable, Identifiable, Hashable {
    public var id: URL { url }
    public let approved: Approved
    public var url: URL { approved.url }
    public let category: Category
    public let reason: MatchReason
    /// The folder it sits in is not writable for this user.
    public let needsAdmin: Bool
    public let preselected: Bool
    public var size: Int64
    /// Only found because the user switched on a thorough search.
    public var fromThoroughSearch = false
    /// Another installed app uses this too (an app group it declares), so removing it can break that app.
    public var sharedWith: String?
}

public struct ScanResult: Sendable {
    /// The application first, then leftovers ordered by category and path.
    public var items: [FoundItem]
    /// Another installed app has the same bundle identifier, so its data is left alone.
    public var otherCopyInstalled: Bool
    public var hints: [Hint] = []
}

/// Decides whether a file name belongs to one app. Pure string logic, no disk access.
struct Matcher: Sendable {
    let ids: [String]
    let names: Set<String>
    let crashPrefixes: [String]
    let teamID: String?
    let groups: Set<String>
    let foreignIDs: [String]
    /// Second component of the main identifier ("google" in com.google.Chrome), when usable.
    let vendor: String?
    /// App names without the vendor in front ("chrome" for "Google Chrome").
    let vendorNames: Set<String>
    /// Names that come from the file name the user sees. Matches on any other name are never preselected.
    let trustedNames: Set<String>
    /// The same names without spaces, hyphens and underscores: "Pulse SMS" also owns "pulse-sms".
    let squashedNames: Set<String>
    let trustedSquashedNames: Set<String>

    static let suffixes = [".plist.lockfile", ".plist", ".savedstate", ".binarycookies",
                           ".sfl4", ".sfl3", ".sfl2", ".sfl", ".bom", ".log"]

    init(app: AppBundle, identifiers: [String], others: [AppBundle]) {
        ids = identifiers
        foreignIDs = others.flatMap(\.identifiers)
        teamID = app.teamID?.lowercased()
        groups = Set(app.appGroups.map { $0.lowercased() })
        var takenNames = Set(others.flatMap { [$0.name, $0.bundleName, $0.executableName] }.compactMap { $0?.lowercased() })
        // "Chrome" must not pass for the Chrome in "Google Chrome" (com.google.Chrome).
        for other in others {
            let parts = other.bundleID?.lowercased().split(separator: ".") ?? []
            guard parts.count >= 3 else { continue }
            let prefix = parts[1] + " "
            for name in [other.name, other.bundleName].compactMap({ $0?.lowercased() }) where name.hasPrefix(prefix) {
                takenNames.insert(String(name.dropFirst(prefix.count)))
            }
        }
        let usable = { (name: String?) -> String? in
            guard let lower = name?.lowercased(), Reserved.isDistinctive(lower), !takenNames.contains(lower) else { return nil }
            return lower
        }
        let parts = ids.first?.split(separator: ".") ?? []
        let vendor = parts.count >= 3 && SafetyPolicy.isUsableVendor(String(parts[1])) ? String(parts[1]) : nil
        let withoutVendor = { (name: String) -> String? in
            guard let vendor, name.hasPrefix(vendor + " ") else { return nil }
            return usable(String(name.dropFirst(vendor.count + 1)))
        }
        self.vendor = vendor
        names = Set([app.name, app.bundleName].compactMap(usable))
        vendorNames = Set(names.compactMap(withoutVendor))
        let visible = usable(app.name)
        trustedNames = Set([visible, visible.flatMap(withoutVendor)].compactMap(\.self))
        let takenSquashed = Set(takenNames.map(Self.squash))
        let variants = { (candidates: Set<String>) in
            Set(candidates.map(Self.squash).filter { $0.count >= 4 && Reserved.isDistinctive($0) && !takenSquashed.contains($0) })
        }
        squashedNames = variants(names)
        trustedSquashedNames = variants(trustedNames)
        crashPrefixes = Array(Set([app.name, app.bundleName, app.executableName].compactMap(usable)))
    }

    /// An identifier claims its exact name, and with three or more components also "<id>.<anything>".
    /// Shorter identifiers ("com.acme") only claim exact names, or they would swallow a whole vendor.
    static func claims(_ id: String, _ name: String) -> Bool {
        if name == id { return true }
        if id.split(separator: ".").count >= 3 { return name.hasPrefix(id + ".") }
        return suffixes.contains { name.hasSuffix($0) && name.dropLast($0.count) == id }
    }

    /// The name without a "group." or team-identifier prefix, in its original case.
    func normalized(_ rawName: String) -> String {
        var name = rawName
        if name.lowercased().hasPrefix("group.") { name.removeFirst("group.".count) }
        if let teamID, name.lowercased().hasPrefix(teamID + ".") { name.removeFirst(teamID.count + 1) }
        return name
    }

    /// The identifier of this app that claims the name, if any.
    /// `contested`: an installed app with a shorter identifier claims it as well ("com.acme.editor" next to
    /// our "com.acme.editor.pro"). Usually ours, but a bundle can pick its identifier to pose as exactly that.
    func identifierMatch(_ rawName: String) -> (own: String, contested: Bool)? {
        let name = normalized(rawName).lowercased()
        guard let own = ids.filter({ Self.claims($0, name) }).max(by: { $0.count < $1.count }) else { return nil }
        let rivals = foreignIDs.filter { Self.claims($0, name) }
        // Another installed app with an equally or more specific identifier owns it.
        if rivals.contains(where: { $0.count >= own.count }) { return nil }
        return (own, !rivals.isEmpty)
    }

    static func squash(_ name: String) -> String {
        name.lowercased().filter { !" -_".contains($0) }
    }

    /// The whole app name, never a part of it; spaces, hyphens and underscores may differ.
    /// Preselected only when it is the name the user sees on the app itself.
    func nameMatch(_ rawName: String, includingVendorNames: Bool = false) -> (MatchReason, Bool)? {
        let name = rawName.lowercased()
        if names.contains(name) || (includingVendorNames && vendorNames.contains(name)) {
            return (.appName, trustedNames.contains(name))
        }
        let squashed = Self.squash(name)
        return squashedNames.contains(squashed) ? (.appName, trustedSquashedNames.contains(squashed)) : nil
    }

    func crashLogMatch(_ rawName: String) -> Bool {
        let name = rawName.lowercased()
        return crashPrefixes.contains { name.hasPrefix($0 + "-20") || name.hasPrefix($0 + "_") }
    }
}

public struct LeftoverScanner: Sendable {
    public let roots: Roots
    public let policy: SafetyPolicy
    /// Also look outside the usual Library folders. What that finds is never ticked for the user.
    public let thorough: Bool

    /// A `policy` passed in must have been made with the same `thorough` setting.
    public init(roots: Roots, policy: SafetyPolicy? = nil, thorough: Bool = false) {
        self.roots = roots
        self.thorough = thorough
        self.policy = policy ?? SafetyPolicy(roots: roots, thorough: thorough)
    }

    /// Throws when the app itself may not be removed; then nothing is scanned.
    /// `locate` finds apps by bundle identifier anywhere on the Mac, so that an app living outside
    /// the application folders ("com.acme.editor.beta" on the Desktop) keeps its files.
    /// `receiptFiles` lists what an installer receipt put on disk; `groupsOf` the app groups another app declares.
    public func scan(_ app: AppBundle, others allApps: [AppBundle], measureSizes: Bool = true,
                     locate: (String) -> [URL] = LaunchServices.locate,
                     receiptFiles: (URL) -> [String] = InstallerReceipts.files,
                     groupsOf: (AppBundle) -> [String] = { $0.withSignatureInfo().appGroups }) throws(SafetyPolicy.Refusal) -> ScanResult {
        let fm = FileManager.default
        // Compared by resolved path: the same app can be described by differently spelled URLs.
        let ownPath = app.url.realPath
        let others = allApps.filter { $0.url.realPath != ownPath }
        let appItem = FoundItem(
            approved: try policy.approve(application: app), category: .application, reason: .application,
            needsAdmin: Self.needsAdmin(app.url),
            preselected: true, size: measureSizes ? DiskUsage.size(of: app.url) : 0)

        var foreign = ForeignLookup(
            appPath: ownPath ?? app.url.path,
            dataFolders: [roots.userLibrary, roots.systemLibrary, roots.userCacheDir, roots.userTempDir].compactMap { $0?.realPath })
        let mainID = app.bundleID?.lowercased()
        if let mainID, others.contains(where: { $0.bundleID?.lowercased() == mainID })
            || foreign.isRegisteredElsewhere(mainID, locate: locate) {
            return ScanResult(items: [appItem], otherCopyInstalled: true)
        }

        // An identifier that another app on this Mac also uses proves nothing about ownership.
        // This also stops a bundle that embeds a helper with someone else's identifier from claiming their data.
        // Nor does one shaped like a file name ("com.victim.app.plist"), which no real app has.
        // Nor one from another namespace: apps embed helpers they did not write, such as a Python or an
        // updater, and those identifiers belong to that software wherever else it is installed.
        let identifiers = Self.ownNamespace(app.identifiers, teamID: app.teamID).filter { id in
            !Matcher.suffixes.contains(where: id.hasSuffix) && !foreign.isRegisteredElsewhere(id, locate: locate)
        }
        let matcher = Matcher(app: app, identifiers: identifiers, others: others)
        // Which other installed app declares each app group; only looked up when this app has groups.
        var groupUsers: [String: String] = [:]
        if !matcher.groups.isEmpty {
            for other in others { for group in groupsOf(other) where groupUsers[group.lowercased()] == nil { groupUsers[group.lowercased()] = other.name } }
        }
        var seen = Set<URL>()
        var leftovers: [FoundItem] = []
        for location in roots.locations + (thorough ? roots.thoroughLocations : []) {
            guard let children = try? fm.contentsOfDirectory(atPath: location.url.path) else { continue }
            for child in children {
                let url = location.url.appending(path: child)
                if location.nesting, let vendor = matcher.vendor, child.lowercased() == vendor {
                    // "Application Support/Google/Chrome": look one level down, never take the vendor folder itself.
                    for nested in (try? fm.contentsOfDirectory(atPath: url.path)) ?? [] {
                        let nestedURL = url.appending(path: nested)
                        var found: (MatchReason, Bool)?
                        if let (own, contested) = matcher.identifierMatch(nested) {
                            found = foreign.owns(matcher.normalized(nested), beyond: own, locate: locate) ? nil
                                : (contested ? .contestedID : .bundleID, !contested)
                        } else {
                            found = matcher.nameMatch(nested, includingVendorNames: true)
                        }
                        guard let (reason, preselected) = found, let approved = try? policy.approve(leftover: nestedURL, insideVendorFolder: vendor),
                              seen.insert(nestedURL).inserted else { continue }
                        leftovers.append(FoundItem(
                            approved: approved, category: location.category, reason: reason, needsAdmin: Self.needsAdmin(nestedURL),
                            preselected: preselected, size: measureSizes ? DiskUsage.size(of: nestedURL) : 0))
                    }
                }
                guard let (reason, preselected) = match(child, at: url, rule: location.rule, matcher: matcher, app: app, mainID: mainID, foreign: &foreign, locate: locate),
                      let approved = try? policy.approve(leftover: url),
                      seen.insert(url).inserted else { continue }
                // An app group or launchd job is the app's own unless another installed app uses it as well.
                let sharedWith = switch reason {
                case .appGroup: groupUsers[child.lowercased()]
                case .launchdJob: Self.otherUser(ofJob: url, others: others, own: app)
                default: String?.none
                }
                leftovers.append(FoundItem(
                    approved: approved, category: location.category, reason: reason, needsAdmin: Self.needsAdmin(url),
                    preselected: preselected && !location.thorough && sharedWith == nil, size: measureSizes ? DiskUsage.size(of: url) : 0,
                    fromThoroughSearch: location.thorough, sharedWith: sharedWith))
            }
        }
        if thorough {
            leftovers += installedFiles(of: app, others: others, vendor: matcher.vendor, found: leftovers, seen: &seen,
                                        measureSizes: measureSizes, receiptFiles: receiptFiles)
        }
        let order = Category.allCases
        leftovers.sort {
            let (a, b) = (order.firstIndex(of: $0.category)!, order.firstIndex(of: $1.category)!)
            return a != b ? a < b : $0.url.path < $1.url.path
        }
        return ScanResult(items: [appItem] + leftovers, otherCopyInstalled: false,
                          hints: hints(for: app))
    }

    /// The main identifier, and the embedded ones that share its first two components ("com.acme.").
    static func ownNamespace(_ identifiers: [String], teamID: String?) -> [String] {
        guard let main = identifiers.first else { return [] }
        let parts = main.split(separator: ".")
        // In a namespace many developers share ("com.github.<user>") the third part says whose it is.
        let width = OrphanScanner.sharedNamespaces.contains(parts.prefix(2).joined(separator: ".")) ? 3 : 2
        let namespace = (parts.count > width ? parts.prefix(width).joined(separator: ".") : main) + "."
        let team = teamID.map { $0.lowercased() + "." }
        return identifiers.filter { id in
            let bare = team.flatMap { id.hasPrefix($0) ? String(id.dropFirst($0.count)) : nil } ?? id
            return id == main || bare.hasPrefix(namespace)
        }
    }

    /// Single files that an installer package of this app put in system areas, read from the package's own list.
    /// A receipt counts as the app's when it is named after the app, or when its list contains the app or
    /// something already found for it. Only receipts of the same vendor are opened at all.
    private func installedFiles(of app: AppBundle, others: [AppBundle], vendor: String?, found: [FoundItem], seen: inout Set<URL>,
                                measureSizes: Bool, receiptFiles: (URL) -> [String]) -> [FoundItem] {
        let fm = FileManager.default
        // Every path in one spelling, with the folder resolved: the same file must not show up twice.
        let canonical = { (path: String) -> String in
            let url = URL(filePath: path)
            return (url.deletingLastPathComponent().realPath ?? url.deletingLastPathComponent().path) + "/" + url.lastPathComponent
        }
        let appPath = app.url.realPath ?? app.url.path
        let foundPaths = found.map { canonical($0.url.path) }
        let vendorPrefix = app.identifiers.first.flatMap { id -> String? in
            let prefix = OrphanScanner.prefix(id, components: 2)
            return vendor == nil || OrphanScanner.sharedNamespaces.contains(prefix) ? nil : prefix + "."
        }
        let receipts = ((try? fm.contentsOfDirectory(atPath: roots.receipts.path)) ?? []).sorted()
            .filter { $0.lowercased().hasSuffix(".bom") }.map { roots.receipts.appending(path: $0) }
        var items: [FoundItem] = []
        func add(_ url: URL, _ category: Category, _ approved: Approved?) {
            guard let approved, seen.insert(url).inserted else { return }
            items.append(FoundItem(approved: approved, category: category, reason: .installerReceipt, needsAdmin: Self.needsAdmin(url),
                                   preselected: false, size: measureSizes ? DiskUsage.size(of: url) : 0, fromThoroughSearch: true))
        }
        let otherApps = others.compactMap { $0.url.realPath }
        let marks = ([app.bundleID] + [app.name, app.bundleName, app.executableName]).compactMap { $0?.lowercased() }
            .filter(Reserved.isDistinctive)
        for bom in receipts.prefix(400) {
            let named = seen.contains(bom)
            guard named || vendorPrefix.map(bom.lastPathComponent.lowercased().hasPrefix) == true else { continue }
            // shortcut: only the first 5000 lines of a receipt are read, raise it if a real installer needs more
            let files = receiptFiles(bom).prefix(5000).map(canonical)
            // A receipt that also installs another app is a suite; which of its files are this app's is unknown.
            let installsAnotherApp = files.contains { file in otherApps.contains { file == $0 || file.hasPrefix($0 + "/") } }
            let listsApp = files.contains { $0 == appPath || $0.hasPrefix(appPath + "/") || foundPaths.contains($0) }
            guard !installsAnotherApp, named || listsApp else { continue }
            for receipt in [bom, bom.deletingPathExtension().appendingPathExtension("plist")] {
                add(receipt, .receipts, try? policy.approve(leftover: receipt))
            }
            for path in files where path != appPath && !path.hasPrefix(appPath + "/")
                && !foundPaths.contains(where: { path == $0 || path.hasPrefix($0 + "/") }) {
                // From a receipt that is only linked to the app by its contents, take the files that carry its name.
                guard named || marks.contains(where: path.lowercased().contains) else { continue }
                let url = URL(filePath: path)
                add(url, .installedFiles, try? policy.approve(installedFile: url))
            }
        }
        return items
    }

    private func hints(for app: AppBundle) -> [Hint] {
        var hints: [Hint] = []
        if !Self.networkConfigurationOwners(in: roots.networkExtensionStore).isDisjoint(with: app.identifiers) {
            hints.append(.vpnConfiguration)
        }
        let loginItems = app.url.appending(path: "Contents/Library/LoginItems").path
        if !((try? FileManager.default.contentsOfDirectory(atPath: loginItems)) ?? []).isEmpty { hints.append(.loginItem) }
        return hints
    }

    private func match(_ name: String, at url: URL, rule: Rule, matcher: Matcher, app: AppBundle, mainID: String?,
                       foreign: inout ForeignLookup, locate: (String) -> [URL]) -> (MatchReason, Bool)? {
        // In the home folder the name carries a leading dot: ".acme" is judged as "acme".
        let name = rule == .dotName ? String(name.dropFirst()) : name
        if rule == .dotName, url.lastPathComponent.first != "." { return nil }
        if ![.crashLog, .linkIntoApp, .pathsFile].contains(rule), let (own, contested) = matcher.identifierMatch(name) {
            return foreign.owns(matcher.normalized(name), beyond: own, locate: locate) ? nil
                : (contested ? .contestedID : .bundleID, !contested)
        }
        let appPaths = Set([app.url.path, app.url.realPath].compactMap(\.self))
        let pointsIntoApp = { (path: String) in appPaths.contains { path == $0 || path.hasPrefix($0 + "/") } }
        switch rule {
        case .dotName:
            return matcher.nameMatch(name)
        case .plugin:
            return matcher.nameMatch((name as NSString).deletingPathExtension)
        case .linkIntoApp:
            // Resolved by the system rather than by hand: /tmp, /etc and /var are themselves links on macOS.
            guard (try? FileManager.default.destinationOfSymbolicLink(atPath: url.path)) != nil,
                  let resolved = url.realPath else { return nil }
            return pointsIntoApp(resolved) ? (.linkIntoApp, false) : nil
        case .pathsFile:
            // shortcut: reads at most 64 KB, paths.d files are a few lines
            guard let handle = FileHandle(forReadingAtPath: url.path) else { return nil }
            defer { try? handle.close() }
            let text = String(decoding: (try? handle.read(upToCount: 65_536)) ?? Data(), as: UTF8.self)
            let lines = text.split(whereSeparator: \.isNewline).map { $0.trimmingCharacters(in: .whitespaces) }
            return lines.contains { !$0.contains("..") && pointsIntoApp($0) } ? (.linkIntoApp, false) : nil
        case .identifier:
            return nil
        case .identifierOrName:
            return matcher.nameMatch(name)
        case .group:
            return matcher.groups.contains(name.lowercased()) ? (.appGroup, true) : nil
        case .crashLog:
            return matcher.crashLogMatch(name) ? (.crashLog, true) : nil
        case .launchd:
            return Self.launchdJob(at: url, belongsTo: app, mainID: mainID) ? (.launchdJob, true) : nil
        }
    }

    /// Moving an item needs write access to the folder it is in, and for a folder also to the folder itself.
    /// Apps put in place by an installer package belong to root, so a normal user cannot move them.
    static func needsAdmin(_ url: URL) -> Bool {
        let fm = FileManager.default
        if !fm.isWritableFile(atPath: url.deletingLastPathComponent().path) { return true }
        let isFolder = (try? url.resourceValues(forKeys: [.isDirectoryKey, .isSymbolicLinkKey]))
            .map { $0.isDirectory == true && $0.isSymbolicLink != true } ?? false
        return isFolder && !fm.isWritableFile(atPath: url.path)
    }

    /// The apps that own a VPN or network filter configuration. The store is a keyed archive that also lists
    /// every app the firewall knows, so only the "Application" of each configuration counts.
    static func networkConfigurationOwners(in store: URL) -> Set<String> {
        guard let data = try? Data(contentsOf: store),
              let plist = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any],
              let objects = plist["$objects"] as? [Any] else { return [] }
        // References inside a keyed archive are opaque; their description carries the index they point to.
        func resolve(_ value: Any?) -> Any? {
            guard let value else { return nil }
            guard let match = String(describing: value).firstMatch(of: /CFKeyedArchiverUID.*value = (\d+)/),
                  let index = Int(match.1), objects.indices.contains(index) else { return value }
            return objects[index]
        }
        var owners = Set<String>()
        for case let object as [String: Any] in objects
        where (resolve(object["$class"]) as? [String: Any])?["$classname"] as? String == "NEConfiguration" {
            if let owner = resolve(object["Application"]) as? String { owners.insert(owner.lowercased()) }
        }
        return owners
    }

    /// A launchd job belongs to the app when its program lives inside the bundle or it names the app's identifier.
    static func launchdJob(at plist: URL, belongsTo app: AppBundle, mainID: String?) -> Bool {
        guard plist.pathExtension.lowercased() == "plist", let data = try? Data(contentsOf: plist),
              let job = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any] else { return false }
        let program = (job["Program"] as? String) ?? (job["ProgramArguments"] as? [String])?.first
        if let program, program.hasPrefix(app.url.path + "/") { return true }
        return mainID.map { id in associatedIDs(job).contains(id) } ?? false
    }

    /// Another installed app a launchd job also names, such as the other apps of an office suite.
    static func otherUser(ofJob plist: URL, others: [AppBundle], own app: AppBundle) -> String? {
        guard let data = try? Data(contentsOf: plist),
              let job = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any] else { return nil }
        let own = Set(app.identifiers.map { $0.lowercased() })
        let associated = associatedIDs(job).subtracting(own)
        return others.first { $0.bundleID.map { associated.contains($0.lowercased()) } ?? false }?.name
    }

    private static func associatedIDs(_ job: [String: Any]) -> Set<String> {
        let ids = (job["AssociatedBundleIdentifiers"] as? [String]) ?? (job["AssociatedBundleIdentifiers"] as? String).map { [$0] } ?? []
        return Set(ids.map { $0.lowercased() })
    }
}

extension Rule: Equatable {}

/// Asks Launch Services whether "<own id>.<more>" is really the identifier of another app.
struct ForeignLookup {
    let appPath: String
    let dataFolders: [String]
    private var cache: [String: Bool] = [:]

    init(appPath: String, dataFolders: [String]) {
        self.appPath = appPath
        self.dataFolders = dataFolders
    }

    mutating func owns(_ name: String, beyond own: String, locate: (String) -> [URL]) -> Bool {
        let parts = name.split(separator: ".")
        let ownCount = own.split(separator: ".").count
        guard parts.count > ownCount else { return false }
        for count in (ownCount + 1)...min(parts.count, ownCount + 3) {
            if isRegisteredElsewhere(parts.prefix(count).joined(separator: "."), locate: locate) { return true }
        }
        return false
    }

    /// An app with this identifier exists outside our bundle. Copies in the Trash do not count, and
    /// neither do copies inside a Library folder: those are payloads apps keep of themselves
    /// (Discord and others store a second copy under Application Support), not installed apps.
    mutating func isRegisteredElsewhere(_ identifier: String, locate: (String) -> [URL]) -> Bool {
        let key = identifier.lowercased()
        if let known = cache[key] { return known }
        let result = locate(identifier).contains { url in
            guard let path = url.realPath, !url.pathComponents.contains(where: { $0 == ".Trash" || $0 == ".Trashes" }),
                  !dataFolders.contains(where: { path.hasPrefix($0 + "/") }) else { return false }
            return path != appPath && !path.hasPrefix(appPath + "/")
        }
        cache[key] = result
        return result
    }
}

public enum LaunchServices {
    /// Every app registered for a bundle identifier, wherever it is stored.
    public static let locate: @Sendable (String) -> [URL] = { identifier in
        (LSCopyApplicationURLsForBundleIdentifier(identifier as CFString, nil)?.takeRetainedValue() as? [URL]) ?? []
    }
}
