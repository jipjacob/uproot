import Foundation
@testable import UprootCore

/// A fake Mac inside a temporary folder. No test touches the real home folder or real apps.
final class Fixture {
    let base: URL
    let roots: Roots
    private let fm = FileManager.default

    var home: URL { roots.home }
    var library: URL { roots.userLibrary }
    var applications: URL { roots.applicationDirs[0] }
    var trash: URL { home.appending(path: ".Trash") }
    var policy: SafetyPolicy { SafetyPolicy(roots: roots, ownBundle: nil) }
    var scanner: LeftoverScanner { LeftoverScanner(roots: roots, policy: policy) }

    /// Scans without consulting the real Launch Services database or installer receipts.
    func scan(_ app: AppBundle, thorough: Bool = false, locate: (String) -> [URL] = { _ in [] },
              receiptFiles: (URL) -> [String] = { _ in [] }) throws -> ScanResult {
        try LeftoverScanner(roots: roots, policy: thorough ? thoroughPolicy : policy, thorough: thorough)
            .scan(app, others: installed, locate: locate, receiptFiles: receiptFiles)
    }
    var thoroughPolicy: SafetyPolicy { SafetyPolicy(roots: roots, ownBundle: nil, thorough: true) }
    var installed: [AppBundle] { AppCatalog.installedApps(in: roots) }

    init() throws {
        base = fm.temporaryDirectory.appending(path: "UprootTests-\(UUID().uuidString)")
        let home = base.appending(path: "Users/tester")
        roots = Roots(
            home: home,
            systemLibrary: base.appending(path: "Library"),
            applicationDirs: [base.appending(path: "Applications"), home.appending(path: "Applications")],
            receipts: base.appending(path: "private/var/db/receipts"),
            sharedFolder: base.appending(path: "Users/Shared"),
            localBin: base.appending(path: "usr/local/bin"),
            pathsDir: base.appending(path: "etc/paths.d"))
        let folders = (roots.locations + roots.thoroughLocations).map(\.url) + roots.applicationDirs
            + [trash, home.appending(path: "Documents"), home.appending(path: "Downloads")]
        for folder in folders { try fm.createDirectory(at: folder, withIntermediateDirectories: true) }
    }

    // Test-only cleanup of the temporary tree this fixture created.
    deinit { try? fm.removeItem(at: base) }

    @discardableResult
    func app(_ name: String, id: String?, in folder: URL? = nil, nested: [String] = [], executable: String? = nil,
             bundleName: String? = nil) throws -> AppBundle {
        let url = (folder ?? applications).appending(path: "\(name).app")
        try writeBundle(at: url, id: id, executable: executable ?? name, bundleName: bundleName)
        for (index, nestedID) in nested.enumerated() {
            try writeBundle(at: url.appending(path: "Contents/PlugIns/Extension\(index).appex"), id: nestedID, executable: "ext")
        }
        return AppBundle(url: url)!
    }

    private func writeBundle(at url: URL, id: String?, executable: String, bundleName: String? = nil) throws {
        try fm.createDirectory(at: url.appending(path: "Contents/MacOS"), withIntermediateDirectories: true)
        var info: [String: Any] = ["CFBundleExecutable": executable, "CFBundleShortVersionString": "1.0"]
        info["CFBundleIdentifier"] = id
        info["CFBundleName"] = bundleName
        try PropertyListSerialization.data(fromPropertyList: info, format: .xml, options: 0)
            .write(to: url.appending(path: "Contents/Info.plist"))
        try Data(count: 64).write(to: url.appending(path: "Contents/MacOS/\(executable)"))
    }

    /// Creates a file; `path` is relative to the fake ~/Library unless `root` is given.
    @discardableResult
    func file(_ path: String, in root: URL? = nil, contents: Data = Data(count: 16)) throws -> URL {
        let url = (root ?? library).appending(path: path)
        try fm.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try contents.write(to: url)
        return url
    }

    /// Creates a folder with one file in it.
    @discardableResult
    func folder(_ path: String, in root: URL? = nil) throws -> URL {
        try file(path + "/data.bin", in: root).deletingLastPathComponent()
    }

    func exists(_ url: URL) -> Bool { fm.fileExists(atPath: url.path) }

    /// Stands in for the system Trash: moves into the fake ~/.Trash.
    var fakeTrash: Remover.Trash {
        let trash = trash
        return { url in
            let destination = trash.appending(path: UUID().uuidString + "-" + url.lastPathComponent)
            try FileManager.default.moveItem(at: url, to: destination)
            return destination
        }
    }

    /// Paths of found items relative to the fixture base, for compact assertions.
    func relative(_ items: [FoundItem]) -> Set<String> {
        let prefix = base.realPath! + "/"
        // Only the folder is resolved: an item that is itself a link must show as the link, not its target.
        return Set(items.map { item in
            let folder = item.url.deletingLastPathComponent().realPath ?? item.url.deletingLastPathComponent().path
            return (folder + "/" + item.url.lastPathComponent).replacingOccurrences(of: prefix, with: "")
        })
    }
}
