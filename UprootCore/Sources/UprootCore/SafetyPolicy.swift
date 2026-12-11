import Foundation

/// A path the safety policy has approved for moving to the Trash.
/// Only `SafetyPolicy` can create one, so nothing reaches the Trash without passing it.
public struct Approved: Sendable, Hashable {
    /// Which rule approved it; the check right before removal runs that same rule again.
    fileprivate enum Rule: Hashable, Sendable { case application, leftover, vendorFolder(String), installedFile }

    public let url: URL
    fileprivate let rule: Rule
    public var isApplication: Bool { rule == .application }

    fileprivate init(url: URL, rule: Rule) {
        self.url = url
        self.rule = rule
    }
}

/// The single gate in front of every removal. It is an allowlist: a path is refused unless it is
/// a direct child of a known leftover folder, or an app in an applications folder or the home folder.
public struct SafetyPolicy: Sendable {
    public enum Refusal: Error, Equatable, Sendable {
        case invalidPath, protectedName, outsideKnownLocations
        case notAnApplication, appleApplication, insideAnotherBundle, uprootItself
    }

    private let leftoverParents: Set<String>
    private let nestingParents: Set<String>
    private let applicationRoots: [String]
    private let home: String?
    private let userLibrary: String?
    private let ownBundle: String?
    private let userTrash: String?
    /// Folders where only hidden ".name" items may be approved: the home folder, in a thorough search.
    private let hiddenParents: Set<String>
    /// Where an installer package may have put single files: /Library, /usr/local and /etc/paths.d.
    private let installRoots: [String]

    /// `thorough` widens the allowlist with the places a thorough search looks in. Leave it off otherwise.
    public init(roots: Roots, ownBundle: URL? = Bundle.main.bundleURL, thorough: Bool = false) {
        let locations = roots.locations + (thorough ? roots.thoroughLocations : [])
        leftoverParents = Set(locations.compactMap(\.url.realPath))
        hiddenParents = thorough ? Set([roots.home.realPath].compactMap(\.self)) : []
        installRoots = thorough ? [roots.systemLibrary, roots.localBin?.deletingLastPathComponent(), roots.pathsDir]
            .compactMap { $0?.realPath } : []
        nestingParents = Set(roots.locations.filter(\.nesting).compactMap(\.url.realPath))
        applicationRoots = roots.applicationDirs.compactMap(\.realPath)
        home = roots.home.realPath
        userLibrary = roots.userLibrary.realPath
        self.ownBundle = ownBundle?.realPath
        userTrash = roots.trash.realPath
    }

    public func approve(leftover url: URL) throws(Refusal) -> Approved {
        try validateShape(of: url)
        let parent = url.deletingLastPathComponent().realPath
        // In the home folder only hidden ".name" items qualify; everywhere else hidden items never do.
        try validateName(of: url, hidden: parent.map(hiddenParents.contains) ?? false)
        guard let parent, leftoverParents.contains(parent) else { throw .outsideKnownLocations }
        // A folder that itself collects leftovers of many apps is never a leftover of one.
        if let real = url.realPath, leftoverParents.contains(real) { throw .protectedName }
        return Approved(url: url, rule: .leftover)
    }

    /// A leftover one level deeper, in a real folder named after the app's vendor
    /// ("Application Support/Google/Chrome"). The vendor folder itself is never approved.
    public func approve(leftover url: URL, insideVendorFolder vendor: String) throws(Refusal) -> Approved {
        try validateShape(of: url)
        try validateName(of: url)
        let parent = url.deletingLastPathComponent()
        guard Self.isUsableVendor(vendor), parent.lastPathComponent.lowercased() == vendor.lowercased(),
              let realParent = parent.realPath, let container = parent.deletingLastPathComponent().realPath,
              nestingParents.contains(container),
              realParent == container + "/" + parent.lastPathComponent else { throw .outsideKnownLocations }
        return Approved(url: url, rule: .vendorFolder(vendor))
    }

    /// A single file or link that an installer package put in a system area, found through the package's
    /// own file list. Folders are never approved this way: other software may share them.
    public func approve(installedFile url: URL) throws(Refusal) -> Approved {
        try validateShape(of: url)
        try validateName(of: url)
        guard Self.isFileOrLink(url) else { throw .invalidPath }
        guard isInstallArea(url) else { throw .outsideKnownLocations }
        return Approved(url: url, rule: .installedFile)
    }

    static func isFileOrLink(_ url: URL) -> Bool {
        var info = stat()
        return lstat(url.path, &info) == 0 && [S_IFREG, S_IFLNK].contains(info.st_mode & S_IFMT)
    }

    /// Folders under /Library that hold the system's own state, or code many apps share.
    static let sensitiveSystemFolders: Set<String> = [
        "keychains", "security", "updates", "printers", "frameworks", "extensions", "systemextensions",
        "filesystems", "coreservices", "sandbox", "apple", "developer", "managed preferences", "trustedcertificates",
    ]

    private func isInstallArea(_ url: URL) -> Bool {
        guard let parent = url.deletingLastPathComponent().realPath else { return false }
        let components = (parent + "/" + url.lastPathComponent).split(separator: "/").map { $0.lowercased() }
        let bundleKinds: Set<String> = ["app", "appex", "bundle", "framework", "plugin", "xpc", "kext", "component",
                                        "vst", "vst3", "prefpane", "saver", "qlgenerator", "mdimporter", "driver"]
        guard !components.contains(where: { $0.hasPrefix("com.apple.") || $0 == "apple" }),
              // One file is never taken out of a bundle: other software may still load that bundle.
              !components.dropLast().contains(where: { bundleKinds.contains(($0 as NSString).pathExtension) }),
              // Nor anything in /Library/Preferences/SystemConfiguration, the network setup of the Mac.
              !components.contains("systemconfiguration") else { return false }
        return installRoots.contains { root in
            guard parent == root || parent.hasPrefix(root + "/") else { return false }
            let below = parent.dropFirst(root.count).split(separator: "/").first.map { $0.lowercased() }
            return !(below.map(Self.sensitiveSystemFolders.contains) ?? false)
        }
    }

    static func isUsableVendor(_ vendor: String) -> Bool {
        vendor.count >= 3 && vendor.lowercased() != "apple" && !vendor.contains("/") && !vendor.hasPrefix(".")
    }

    public func approve(application app: AppBundle) throws(Refusal) -> Approved {
        try validateApplicationPath(app.url)
        guard !app.isApple else { throw .appleApplication }
        var info = stat()
        guard lstat(app.url.path, &info) == 0, info.st_mode & S_IFMT == S_IFDIR,
              let real = app.url.realPath else { throw .notAnApplication }
        if let ownBundle, ownBundle == real || ownBundle.hasPrefix(real + "/") { throw .uprootItself }
        return Approved(url: app.url, rule: .application)
    }

    /// Re-checks an approval right before acting on it; the disk may have changed since the scan.
    public func stillApproves(_ approved: Approved) -> Bool {
        switch approved.rule {
        case .leftover: return (try? approve(leftover: approved.url)) != nil
        case .vendorFolder(let vendor): return (try? approve(leftover: approved.url, insideVendorFolder: vendor)) != nil
        case .installedFile: return (try? approve(installedFile: approved.url)) != nil
        case .application: break
        }
        var info = stat()
        return (try? validateApplicationPath(approved.url)) != nil
            && lstat(approved.url.path, &info) == 0 && info.st_mode & S_IFMT == S_IFDIR
    }

    /// Directly inside this user's Trash, on the startup disk or on another volume.
    public func isInTrash(_ url: URL) -> Bool {
        guard let parent = url.deletingLastPathComponent().realPath else { return false }
        if let userTrash, parent == userTrash { return true }
        let parts = parent.split(separator: "/")
        return parts.count == 4 && parts[0] == "Volumes" && parts[2] == ".Trashes" && parts[3] == String(getuid())
    }

    /// Whether a trashed item may be moved back to `url`.
    public func allowsRestore(to url: URL, isApplication: Bool) -> Bool {
        if isApplication { return (try? validateApplicationPath(url)) != nil }
        let vendor = url.deletingLastPathComponent().lastPathComponent
        if (try? approve(leftover: url)) != nil || (try? approve(leftover: url, insideVendorFolder: vendor)) != nil { return true }
        return (try? validateShape(of: url)) != nil && (try? validateName(of: url)) != nil && isInstallArea(url)
    }

    private func validateApplicationPath(_ url: URL) throws(Refusal) {
        try validateShape(of: url)
        try validateName(of: url)
        guard url.pathExtension.lowercased() == "app" else { throw .notAnApplication }
        let bundleKinds: Set<String> = ["app", "appex", "bundle", "framework", "plugin", "xpc"]
        guard let parent = url.deletingLastPathComponent().realPath else { throw .invalidPath }
        // Both as written and resolved: a link can lead into another app's bundle.
        let ancestors = url.deletingLastPathComponent().pathComponents + parent.split(separator: "/").map(String.init)
        guard !ancestors.contains(where: { bundleKinds.contains(($0 as NSString).pathExtension.lowercased()) }) else {
            throw .insideAnotherBundle
        }
        let inside = { (root: String) in parent == root || parent.hasPrefix(root + "/") }
        let inApplications = applicationRoots.contains(where: inside)
        let inHome = home.map(inside) ?? false
        let inLibrary = userLibrary.map(inside) ?? false
        guard inApplications || (inHome && !inLibrary) else { throw .outsideKnownLocations }
    }

    private func validateShape(of url: URL) throws(Refusal) {
        let components = url.pathComponents
        guard url.isFileURL, components.first == "/", components.count >= 2,
              !components.contains(".."), !components.contains(".") else { throw .invalidPath }
    }

    /// `hidden`: the item must be a ".name"; the checks then apply to the part after the dot.
    private func validateName(of url: URL, hidden: Bool = false) throws(Refusal) {
        var name = url.lastPathComponent
        if hidden {
            guard name.hasPrefix("."), name.count > 1 else { throw .invalidPath }
            name.removeFirst()
        }
        guard !name.isEmpty, name != "/", !name.hasPrefix("."),
              !name.unicodeScalars.contains(where: CharacterSet.controlCharacters.contains) else { throw .invalidPath }
        let lower = name.lowercased()
        guard !lower.hasPrefix("com.apple."), !lower.contains(".com.apple."),
              !Reserved.names.contains(lower) else { throw .protectedName }
    }
}
