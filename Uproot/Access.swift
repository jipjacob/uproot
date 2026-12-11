import AppKit
import Observation
import UprootCore

/// Folder access for the sandboxed (Mac App Store) build. Outside the sandbox everything is already reachable.
@Observable final class Access {
    enum Folder: String, CaseIterable, Identifiable {
        case library, applications
        var id: String { rawValue }

        var url: URL {
            switch self {
            case .library: Roots.realHome.appending(path: "Library", directoryHint: .isDirectory)
            case .applications: URL(filePath: "/Applications", directoryHint: .isDirectory)
            }
        }
    }

    static let isSandboxed = ProcessInfo.processInfo.environment["APP_SANDBOX_CONTAINER_ID"] != nil

    private(set) var granted: Set<Folder> = []
    /// Set when the user picked a folder that does not contain the one that was asked for.
    private(set) var wrongChoice: Folder?

    var isComplete: Bool { !Self.isSandboxed || granted.count == Folder.allCases.count }

    init() {
        guard Self.isSandboxed else { return }
        for folder in Folder.allCases {
            guard let data = UserDefaults.standard.data(forKey: key(folder)) else { continue }
            var stale = false
            guard let url = try? URL(resolvingBookmarkData: data, options: .withSecurityScope, bookmarkDataIsStale: &stale),
                  // Access stays open for the lifetime of the app; it is the app's whole purpose.
                  url.startAccessingSecurityScopedResource() else { continue }
            if stale { save(url, for: folder) }
            markCovered(by: url)
        }
    }

    func request(_ folder: Folder) {
        let panel = NSOpenPanel()
        panel.directoryURL = folder.url
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.allowsMultipleSelection = false
        panel.showsHiddenFiles = true
        panel.prompt = String(localized: "Grant Access")
        panel.message = switch folder {
        case .library: String(localized: "Uproot needs your Library folder to find what apps leave behind. Click Grant Access.")
        case .applications: String(localized: "Uproot needs the Applications folder to move apps to the Trash. Click Grant Access.")
        }
        guard panel.runModal() == .OK, let url = panel.url else { return }
        guard Self.covers(url, folder.url) else { wrongChoice = folder; return }
        wrongChoice = nil
        save(url, for: folder)
        _ = url.startAccessingSecurityScopedResource()
        markCovered(by: url)
    }

    private func markCovered(by url: URL) {
        for folder in Folder.allCases where Self.covers(url, folder.url) { granted.insert(folder) }
    }

    private func save(_ url: URL, for folder: Folder) {
        guard let data = try? url.bookmarkData(options: .withSecurityScope) else { return }
        UserDefaults.standard.set(data, forKey: key(folder))
    }

    private func key(_ folder: Folder) -> String { "access.\(folder.rawValue)" }

    /// The chosen folder is the wanted folder or one of its parents.
    static func covers(_ chosen: URL, _ wanted: URL) -> Bool {
        let (chosen, wanted) = (chosen.standardizedFileURL.path, wanted.standardizedFileURL.path)
        return chosen == wanted || chosen == "/" || wanted.hasPrefix(chosen.hasSuffix("/") ? chosen : chosen + "/")
    }
}
