import Foundation

/// Leftovers named after one bundle identifier for which no app is installed.
public struct OrphanGroup: Sendable, Identifiable {
    public var id: String { identifier }
    /// First three components of the bundle identifier, e.g. "com.acme.editor".
    public let identifier: String
    public var items: [FoundItem]
    /// An installed app from the same developer. An older version of it may have left these files
    /// behind, or it may still use them.
    public let relatedApp: String?
    /// When any of the files last changed; recent changes mean something still uses them.
    public let lastChanged: Date?

    public var vendorStillInstalled: Bool { relatedApp != nil }
    public var size: Int64 { items.reduce(0) { $0 + $1.size } }
}

public struct OrphanScanner: Sendable {
    public let roots: Roots
    public let policy: SafetyPolicy

    public init(roots: Roots, policy: SafetyPolicy? = nil) {
        self.roots = roots
        self.policy = policy ?? SafetyPolicy(roots: roots)
    }

    /// Identifier prefixes shared by unrelated developers; they say nothing about who made something.
    static let sharedNamespaces: Set<String> = ["com.electron", "com.github", "io.github", "org.github", "com.todesktop",
                                                 "com.example", "com.yourcompany", "com.company", "com.googlecode"]

    /// Only names that look like a bundle identifier are considered; nothing is ever preselected.
    /// `isRegistered` lets the caller ask Launch Services about apps outside the application folders.
    /// `teamOf` reads an app's developer team; a sandbox container records the team that owns it.
    public func scan(installed: [AppBundle], isRegistered: (String) -> Bool = { !LaunchServices.locate($0).isEmpty },
                     teamOf: (AppBundle) -> String? = { $0.withSignatureInfo().teamID },
                     measureSizes: Bool = true) -> [OrphanGroup] {
        let fm = FileManager.default
        let installedIDs = installed.flatMap(\.identifiers)
        var registered: [String: Bool] = [:]
        var groups: [String: [FoundItem]] = [:]
        var display: [String: String] = [:]

        for location in roots.locations where location.orphans {
            guard let children = try? fm.contentsOfDirectory(atPath: location.url.path) else { continue }
            for child in children {
                guard let candidate = Self.identifier(fromFileName: child) else { continue }
                let lower = candidate.lowercased()
                let owned = installedIDs.contains { lower == $0 || lower.hasPrefix($0 + ".") || $0.hasPrefix(lower + ".") }
                if owned { continue }
                let key = Self.prefix(lower, components: 3)
                let known = registered[key] ?? {
                    let result = isRegistered(candidate) || isRegistered(Self.prefix(candidate, components: 3))
                    registered[key] = result
                    return result
                }()
                if known { continue }
                let url = location.url.appending(path: child)
                guard let approved = try? policy.approve(leftover: url) else { continue }
                groups[key, default: []].append(FoundItem(
                    approved: approved, category: location.category, reason: .bundleID, needsAdmin: false,
                    preselected: false, size: measureSizes ? DiskUsage.size(of: url) : 0))
                display[key] = display[key] ?? Self.prefix(candidate, components: 3)
            }
        }

        // Who made it: the team recorded in a sandbox container is proof, the identifier prefix a good hint.
        let containerTeams = groups.mapValues { items in
            items.filter { $0.category == .containers }.compactMap { Self.containerTeam(of: $0.url) }
        }
        // Reading every app's signature takes a moment, so only when a container names a team.
        let teams = containerTeams.values.allSatisfy(\.isEmpty) ? [:] : Dictionary(
            installed.compactMap { app in teamOf(app).map { ($0, app.name) } }, uniquingKeysWith: { first, _ in first })
        return groups.map { key, items in
            let vendor = Self.prefix(key, components: 2)
            var related = containerTeams[key]?.lazy.compactMap { teams[$0] }.first
            if related == nil, !Self.sharedNamespaces.contains(vendor) {
                related = installed.first { $0.identifiers.contains { $0.hasPrefix(vendor + ".") } }?.name
            }
            return OrphanGroup(identifier: display[key] ?? key, items: items.sorted { $0.url.path < $1.url.path },
                               relatedApp: related, lastChanged: items.compactMap(Self.lastChanged).max())
        }
        .sorted { $0.identifier.localizedStandardCompare($1.identifier) == .orderedAscending }
    }

    /// The developer team macOS recorded as owner of a sandbox container.
    static func containerTeam(of container: URL) -> String? {
        let file = container.appending(path: ".com.apple.containermanagerd.metadata.plist")
        guard let data = try? Data(contentsOf: file),
              let plist = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any],
              let owners = (plist["MCMMetadataInfo"] as? [String: Any])?["Owners"] as? String,
              let list = try? JSONSerialization.jsonObject(with: Data(owners.utf8)) as? [[String: Any]] else { return nil }
        return list.lazy.compactMap { $0["teamIdentifier"] as? String }.first { !$0.isEmpty }
    }

    /// For a sandbox container the Data folder counts: macOS itself touches the container now and then.
    static func lastChanged(_ item: FoundItem) -> Date? {
        let data = item.url.appending(path: "Data")
        let url = item.category == .containers && FileManager.default.fileExists(atPath: data.path) ? data : item.url
        return try? url.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate
    }

    /// "com.acme.editor.plist" → "com.acme.editor". Nil unless it is a reverse-DNS name of three or more components.
    static func identifier(fromFileName name: String) -> String? {
        var stem = name
        if let suffix = Matcher.suffixes.first(where: { stem.lowercased().hasSuffix($0) }) { stem.removeLast(suffix.count) }
        let lower = stem.lowercased()
        let parts = lower.split(separator: ".", omittingEmptySubsequences: false)
        let allowed = Set("abcdefghijklmnopqrstuvwxyz0123456789-_")
        guard parts.count >= 3, !lower.hasPrefix("com.apple."),
              parts.allSatisfy({ !$0.isEmpty && $0.allSatisfy(allowed.contains) }),
              let first = parts.first, first.count >= 2, first.allSatisfy(\.isLetter) else { return nil }
        return stem
    }

    static func prefix(_ identifier: String, components: Int) -> String {
        identifier.split(separator: ".").prefix(components).joined(separator: ".")
    }
}
