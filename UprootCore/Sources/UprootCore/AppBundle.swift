import Foundation
import Security

public struct AppBundle: Sendable, Identifiable, Hashable {
    public var id: URL { url }
    public let url: URL
    public let bundleID: String?
    /// File name without ".app"; what the user sees in Finder.
    public let name: String
    public let bundleName: String?
    public let executableName: String?
    public let version: String?
    /// Identifiers of extensions, helpers and login items inside the bundle.
    public let nestedBundleIDs: [String]
    /// The helpers, extensions and services inside the bundle.
    let nestedBundles: [URL]
    public var teamID: String?
    public var appGroups: [String] = []

    /// Nil when `url` is not an app bundle with a readable Info.plist.
    public init?(url: URL) {
        guard url.pathExtension.lowercased() == "app",
              let info = Self.infoPlist(of: url) else { return nil }
        self.url = url
        bundleID = info["CFBundleIdentifier"] as? String
        name = url.deletingPathExtension().lastPathComponent
        bundleName = (info["CFBundleDisplayName"] as? String) ?? (info["CFBundleName"] as? String)
        executableName = info["CFBundleExecutable"] as? String
        version = (info["CFBundleShortVersionString"] as? String) ?? (info["CFBundleVersion"] as? String)
        let nested = Self.nestedBundles(in: url)
        nestedBundles = nested.map(\.url)
        nestedBundleIDs = nested.map(\.id)
    }

    public var isApple: Bool {
        (bundleID?.lowercased().hasPrefix("com.apple.") ?? false) || url.path.hasPrefix("/System/")
    }

    /// All identifiers this app owns, lowercased, main identifier first.
    var identifiers: [String] {
        var seen = Set<String>()
        return ([bundleID].compactMap(\.self) + nestedBundleIDs)
            .map { $0.lowercased() }
            .filter { !$0.isEmpty && !$0.hasPrefix("com.apple.") && seen.insert($0).inserted }
    }

    /// Adds team identifier and app groups from the code signature. Reads the signature; does not validate it.
    /// The app groups of the app and of every helper inside it: helpers often declare groups the app does not.
    public func withSignatureInfo() -> AppBundle {
        var copy = self
        let main = Self.signature(of: url)
        copy.teamID = main.team
        var seen = Set<String>()
        copy.appGroups = (main.groups + nestedBundles.flatMap { Self.signature(of: $0).groups })
            .filter { seen.insert($0.lowercased()).inserted }
        return copy
    }

    private static func signature(of bundle: URL) -> (team: String?, groups: [String]) {
        var code: SecStaticCode?
        var info: CFDictionary?
        guard SecStaticCodeCreateWithPath(bundle as CFURL, [], &code) == errSecSuccess, let code,
              SecCodeCopySigningInformation(code, SecCSFlags(rawValue: kSecCSSigningInformation), &info) == errSecSuccess,
              let dict = info as? [String: Any] else { return (nil, []) }
        let entitlements = dict[kSecCodeInfoEntitlementsDict as String] as? [String: Any]
        return (dict[kSecCodeInfoTeamIdentifier as String] as? String,
                entitlements?["com.apple.security.application-groups"] as? [String] ?? [])
    }

    static func infoPlist(of bundle: URL) -> [String: Any]? {
        let candidates = ["Contents/Info.plist", "Info.plist"]
        for candidate in candidates {
            if let data = try? Data(contentsOf: bundle.appending(path: candidate)),
               let plist = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any] {
                return plist
            }
        }
        return nil
    }

    /// Identifiers of every app, extension and service inside the bundle, however deep
    /// (Chrome keeps its helpers under Frameworks/…/Versions/…/Helpers).
    /// Only the bundle's own structure is walked, never its resources, so this stays quick.
    private static func nestedBundles(in app: URL) -> [(url: URL, id: String)] {
        let kinds: Set<String> = ["app", "appex", "xpc", "systemextension"]
        let structure: Set<String> = ["contents", "frameworks", "plugins", "extensions", "xpcservices", "helpers", "library",
                                      "loginitems", "systemextensions", "launchservices", "macos", "versions", "resources",
                                      "sharedsupport"]
        var found: [(url: URL, id: String)] = []
        func walk(_ dir: URL, depth: Int) {
            guard depth < 14, let children = try? FileManager.default.contentsOfDirectory(
                at: dir, includingPropertiesForKeys: [.isDirectoryKey, .isSymbolicLinkKey]) else { return }
            let insideVersions = dir.lastPathComponent.lowercased() == "versions"
            for child in children {
                let values = try? child.resourceValues(forKeys: [.isDirectoryKey, .isSymbolicLinkKey])
                guard values?.isDirectory == true, values?.isSymbolicLink != true else { continue }
                let kind = child.pathExtension.lowercased()
                if kinds.contains(kind), let id = infoPlist(of: child)?["CFBundleIdentifier"] as? String { found.append((child, id)) }
                // A framework is walked through for the helpers inside it; its own identifier is shared by many apps.
                if kinds.contains(kind) || kind == "framework" || insideVersions || structure.contains(child.lastPathComponent.lowercased()) {
                    walk(child, depth: depth + 1)
                }
            }
        }
        walk(app.appending(path: "Contents"), depth: 0)
        return found
    }
}

public enum AppCatalog {
    /// Apps in the application folders, up to two folders deep, never looking inside a bundle.
    public static func installedApps(in roots: Roots) -> [AppBundle] {
        var apps: [AppBundle] = []
        func visit(_ dir: URL, depth: Int) {
            guard let children = try? FileManager.default.contentsOfDirectory(
                at: dir, includingPropertiesForKeys: [.isDirectoryKey, .isSymbolicLinkKey], options: [.skipsHiddenFiles]) else { return }
            for child in children {
                // A link to an app is not an app; the real one is listed where it lives.
                if (try? child.resourceValues(forKeys: [.isSymbolicLinkKey]).isSymbolicLink) == true { continue }
                if child.pathExtension.lowercased() == "app" {
                    if let app = AppBundle(url: child) { apps.append(app) }
                } else if depth < 2, child.pathExtension.isEmpty,
                          (try? child.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) == true {
                    visit(child, depth: depth + 1)
                }
            }
        }
        for dir in roots.applicationDirs { visit(dir, depth: 0) }
        return apps.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }
}

public enum DiskUsage {
    /// Allocated size on disk. Does not follow symlinks.
    public static func size(of url: URL) -> Int64 {
        let keys: Set<URLResourceKey> = [.totalFileAllocatedSizeKey, .fileAllocatedSizeKey]
        func allocated(_ item: URL) -> Int64 {
            let values = try? item.resourceValues(forKeys: keys)
            return Int64(values?.totalFileAllocatedSize ?? values?.fileAllocatedSize ?? 0)
        }
        var total = allocated(url)
        // A link is only as big as the link; what it points to is not part of the item.
        if (try? url.resourceValues(forKeys: [.isSymbolicLinkKey]).isSymbolicLink) == true { return total }
        if let enumerator = FileManager.default.enumerator(at: url, includingPropertiesForKeys: Array(keys), options: []) {
            for case let item as URL in enumerator { total += allocated(item) }
        }
        return total
    }
}
