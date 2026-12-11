import Foundation

/// Every filesystem location Uproot looks at. Injectable so tests run against a fake tree.
public struct Roots: Sendable, Equatable {
    public var home: URL
    public var systemLibrary: URL
    public var applicationDirs: [URL]
    public var receipts: URL
    /// Per-user cache/temp folders under /var/folders (DARWIN_USER_CACHE_DIR / _TEMP_DIR).
    public var userCacheDir: URL?
    public var userTempDir: URL?
    /// Where the system puts trashed items of this user.
    public var trash: URL
    /// Only looked at by a thorough search: /Users/Shared, /usr/local/bin and /etc/paths.d.
    public var sharedFolder: URL?
    public var localBin: URL?
    public var pathsDir: URL?

    public init(home: URL, systemLibrary: URL, applicationDirs: [URL], receipts: URL,
                userCacheDir: URL? = nil, userTempDir: URL? = nil, trash: URL? = nil,
                sharedFolder: URL? = nil, localBin: URL? = nil, pathsDir: URL? = nil) {
        self.trash = trash ?? home.appending(path: ".Trash", directoryHint: .isDirectory)
        self.sharedFolder = sharedFolder
        self.localBin = localBin
        self.pathsDir = pathsDir
        self.home = home
        self.systemLibrary = systemLibrary
        self.applicationDirs = applicationDirs
        self.receipts = receipts
        self.userCacheDir = userCacheDir
        self.userTempDir = userTempDir
    }

    public var userLibrary: URL { home.appending(path: "Library", directoryHint: .isDirectory) }

    /// Where macOS keeps the VPN and network filter configurations of all apps together. Read, never changed.
    var networkExtensionStore: URL { systemLibrary.appending(path: "Preferences/com.apple.networkextension.plist") }

    public static var live: Roots {
        let home = realHome
        return Roots(
            home: home,
            systemLibrary: URL(filePath: "/Library", directoryHint: .isDirectory),
            applicationDirs: [
                URL(filePath: "/Applications", directoryHint: .isDirectory),
                home.appending(path: "Applications", directoryHint: .isDirectory),
            ],
            receipts: URL(filePath: "/private/var/db/receipts", directoryHint: .isDirectory),
            userCacheDir: darwinDir(_CS_DARWIN_USER_CACHE_DIR),
            userTempDir: darwinDir(_CS_DARWIN_USER_TEMP_DIR),
            sharedFolder: URL(filePath: "/Users/Shared", directoryHint: .isDirectory),
            localBin: URL(filePath: "/usr/local/bin", directoryHint: .isDirectory),
            pathsDir: URL(filePath: "/private/etc/paths.d", directoryHint: .isDirectory)
        )
    }

    /// The real home folder. Inside the App Sandbox, Foundation reports the container instead.
    public static var realHome: URL {
        if let pw = getpwuid(getuid()), let dir = pw.pointee.pw_dir {
            return URL(fileURLWithFileSystemRepresentation: dir, isDirectory: true, relativeTo: nil)
        }
        return FileManager.default.homeDirectoryForCurrentUser
    }

    private static func darwinDir(_ name: Int32) -> URL? {
        var buffer = [CChar](repeating: 0, count: Int(PATH_MAX))
        guard confstr(name, &buffer, buffer.count) > 0 else { return nil }
        return URL(fileURLWithFileSystemRepresentation: buffer, isDirectory: true, relativeTo: nil)
    }
}

public enum Category: String, Codable, Sendable, CaseIterable {
    case application, applicationSupport, caches, preferences, containers, savedState
    case webData, logs, launchItems, helperTools, receipts
    // Only found by a thorough search:
    case homeFiles, plugins, commandLine, installedFiles
}

/// How the children of a location are matched to an app.
enum Rule: Sendable {
    case identifier          // bundle identifier only
    case identifierOrName    // bundle identifier, or the exact app name
    case group               // bundle identifier, or an app group from the entitlements
    case crashLog            // "<name>-2026-…" / "<name>_…"
    case launchd             // identifier, or a job whose program lives inside the app
    case dotName             // ".name": identifier or app name after the leading dot
    case plugin              // identifier, or the app name once the extension is dropped ("Name.prefPane")
    case linkIntoApp         // a symbolic link that points into the app bundle
    case pathsFile           // a paths.d file that lists a folder inside the app bundle
}

/// A folder whose direct children are candidates. Nothing deeper is ever touched.
struct Location: Sendable {
    let url: URL
    let category: Category
    let rule: Rule
    var system = false
    var orphans = false
    /// Apps also keep data one level down here, in a folder named after their vendor.
    var nesting = false
    /// Only part of a thorough search; what is found here is never ticked for the user.
    var thorough = false
}

extension Roots {
    var locations: [Location] {
        func user(_ path: String, _ category: Category, _ rule: Rule, orphans: Bool = false) -> Location {
            Location(url: userLibrary.appending(path: path, directoryHint: .isDirectory),
                     category: category, rule: rule, orphans: orphans)
        }
        func shared(_ path: String, _ category: Category, _ rule: Rule) -> Location {
            Location(url: systemLibrary.appending(path: path, directoryHint: .isDirectory),
                     category: category, rule: rule, system: true)
        }
        var all = [
            user("Application Support", .applicationSupport, .identifierOrName, orphans: true),
            user("Application Support/CrashReporter", .logs, .crashLog),
            user("Application Support/com.apple.sharedfilelist/com.apple.LSSharedFileList.ApplicationRecentDocuments",
                 .preferences, .identifier),
            user("Caches", .caches, .identifierOrName, orphans: true),
            user("Caches/com.apple.nsurlsessiond/Downloads", .caches, .identifier),
            user("Caches/com.plausiblelabs.crashreporter.data", .caches, .identifier),
            user("Preferences", .preferences, .identifier, orphans: true),
            user("Preferences/ByHost", .preferences, .identifier),
            user("Containers", .containers, .identifier, orphans: true),
            user("Group Containers", .containers, .group),
            user("Application Scripts", .containers, .group),
            user("Saved Application State", .savedState, .identifier, orphans: true),
            user("HTTPStorages", .webData, .identifier, orphans: true),
            user("WebKit", .webData, .identifier, orphans: true),
            user("Cookies", .webData, .identifier, orphans: true),
            user("Logs", .logs, .identifierOrName, orphans: true),
            user("Logs/DiagnosticReports", .logs, .crashLog),
            user("LaunchAgents", .launchItems, .launchd),
            shared("Application Support", .applicationSupport, .identifierOrName),
            shared("Caches", .caches, .identifier),
            shared("Preferences", .preferences, .identifier),
            shared("Logs", .logs, .identifierOrName),
            shared("Logs/DiagnosticReports", .logs, .crashLog),
            shared("LaunchAgents", .launchItems, .launchd),
            shared("LaunchDaemons", .launchItems, .launchd),
            shared("PrivilegedHelperTools", .helperTools, .identifier),
            Location(url: receipts, category: .receipts, rule: .identifier, system: true),
        ]
        for index in all.indices where all[index].rule == .identifierOrName && all[index].category != .logs {
            all[index].nesting = true
        }
        if let userCacheDir { all.append(Location(url: userCacheDir, category: .caches, rule: .identifier)) }
        if let userTempDir { all.append(Location(url: userTempDir, category: .caches, rule: .identifier)) }
        return all
    }

    /// Places outside the usual Library folders, where a match is less certain or the files may be yours to keep.
    var thoroughLocations: [Location] {
        func place(_ url: URL, _ category: Category, _ rule: Rule, system: Bool = false) -> Location {
            Location(url: url, category: category, rule: rule, system: system, thorough: true)
        }
        func inHome(_ path: String) -> URL { home.appending(path: path, directoryHint: .isDirectory) }
        var all = [
            place(home, .homeFiles, .dotName),
            place(inHome(".config"), .homeFiles, .identifierOrName),
            place(inHome(".local/share"), .homeFiles, .identifierOrName),
            place(inHome(".cache"), .homeFiles, .identifierOrName),
        ]
        if let sharedFolder { all.append(place(sharedFolder, .homeFiles, .identifierOrName)) }
        let plugInFolders = ["Services", "PreferencePanes", "QuickLook", "Screen Savers", "Internet Plug-Ins", "Input Methods",
                             "ColorPickers", "Spotlight", "Audio/Plug-Ins/Components", "Audio/Plug-Ins/VST",
                             "Audio/Plug-Ins/VST3", "Audio/Plug-Ins/HAL", "Audio/Plug-Ins/CLAP"]
        for folder in plugInFolders {
            all.append(place(userLibrary.appending(path: folder, directoryHint: .isDirectory), .plugins, .plugin))
            all.append(place(systemLibrary.appending(path: folder, directoryHint: .isDirectory), .plugins, .plugin, system: true))
        }
        if let localBin { all.append(place(localBin, .commandLine, .linkIntoApp, system: true)) }
        if let pathsDir { all.append(place(pathsDir, .commandLine, .pathsFile, system: true)) }
        return all
    }
}

extension URL {
    /// Canonical path with every symlink resolved; nil when the item does not exist.
    var realPath: String? {
        withUnsafeFileSystemRepresentation { path in
            guard let path, let resolved = realpath(path, nil) else { return nil }
            defer { free(resolved) }
            return String(cString: resolved)
        }
    }
}

/// Names that are too generic, or belong to macOS, to ever be matched or removed by name.
enum Reserved {
    static let names: Set<String> = [
        // macOS-owned folders that do not carry a com.apple. prefix
        "accounts", "addressbook", "animoji", "app store", "appplaceholdersyncd", "assistant",
        "baseband", "byhost", "callhistorydb", "callhistorytransactions", "clouddocs", "cloudkit",
        "contentdelivery", "coresimulator", "crashreporter", "diagnosticreports", "dock", "facetime",
        "fileprovider", "geoservices", "icloud", "knowledge", "metadata", "mobilesync", "networkserviceproxy",
        "syncservices", "databases", "webpush",
        // Apple app names a third-party app could share
        "calendar", "contacts", "finder", "mail", "messages", "music", "notes", "photos", "reminders",
        "safari", "siri", "spotlight", "xcode",
        // vendors and runtimes shared by many apps
        "adobe", "apple", "google", "microsoft", "mozilla", "homebrew", "electron", "java", "node",
        "python", "chromium", "cef",
        // generic words
        "app", "application", "applications", "application support", "cache", "caches", "common",
        "data", "default", "developer", "helper", "installer", "launcher", "library", "logs",
        "preferences", "shared", "system", "temp", "tmp", "uninstaller", "update", "updater", "user",
        // dot folders in the home folder that belong to the system or to tools used by many programs
        "aws", "bash", "bin", "config", "gnupg", "kube", "local", "npm", "profile", "share", "ssh", "trash", "vim", "zsh",
        "bashrc", "bash_profile", "bash_history", "bash_sessions", "zshrc", "zprofile", "zshenv", "zlogin", "zsh_history",
        "zsh_sessions", "gitconfig", "gitignore", "gitignore_global", "viminfo", "vimrc", "netrc", "password-store",
        "cfusertextencoding", "docker", "gradle", "m2", "cargo", "rustup", "pyenv", "nvm", "rbenv", "dropbox",
        "localized", "ds_store", "keychain", "keychains", "lesshst", "python_history", "node_repl_history",
    ]
    /// The same names with spaces, hyphens and underscores removed, for names compared that way.
    static let squashedNames = Set(names.map { $0.filter { !" -_".contains($0) } })

    static func isDistinctive(_ name: String) -> Bool {
        let lower = name.lowercased()
        return name.count >= 3 && !names.contains(lower) && !squashedNames.contains(lower.filter { !" -_".contains($0) })
    }
}
