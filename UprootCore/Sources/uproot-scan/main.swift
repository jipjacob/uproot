import Foundation
import UprootCore

// Read-only dry run. Prints what Uproot would offer to remove; it has no way to remove anything.
// Usage: uproot-scan [--thorough] <App.app> | [--thorough] --all | --orphans
var arguments = Array(CommandLine.arguments.dropFirst())
let thorough = arguments.contains("--thorough")
arguments.removeAll { $0 == "--thorough" }

let roots = Roots.live
let installed = AppCatalog.installedApps(in: roots)
let scanner = LeftoverScanner(roots: roots, thorough: thorough)
let format = { (bytes: Int64) in ByteCountFormatter.string(fromByteCount: bytes, countStyle: .file) }

@MainActor func report(_ app: AppBundle) {
    do {
        let result = try scanner.scan(app.withSignatureInfo(), others: installed)
        print("\n\(app.name)  [\(app.bundleID ?? "no identifier")]\(result.otherCopyInstalled ? "  (other copy installed, data kept)" : "")")
        for item in result.items {
            let flags = (item.preselected ? "x" : " ") + (item.needsAdmin ? "A" : " ")
            print("  [\(flags)] \(item.reason.rawValue.padding(toLength: 16, withPad: " ", startingAt: 0)) \(format(item.size).padding(toLength: 10, withPad: " ", startingAt: 0)) \(item.url.path)\(item.sharedWith.map { "  (shared with \($0))" } ?? "")")
        }
        for hint in result.hints { print("  hint: \(hint)") }
    } catch {
        print("\n\(app.name)  [\(app.bundleID ?? "no identifier")]  refused: \(error)")
    }
}

switch arguments.first {
case "--all":
    installed.forEach(report)
case "--orphans":
    for group in OrphanScanner(roots: roots).scan(installed: installed) {
        let changed = group.lastChanged.map { $0.formatted(date: .numeric, time: .omitted) } ?? "?"
        print("\n\(group.identifier)\(group.relatedApp.map { "  (developer of \($0))" } ?? "")  \(format(group.size))  changed \(changed)")
        for item in group.items { print("  \(item.url.path)") }
    }
case let path?:
    guard let app = AppBundle(url: URL(filePath: path)) else { fatalError("Not an app bundle: \(path)") }
    report(app)
case nil:
    print("Usage: uproot-scan [--thorough] <App.app> | [--thorough] --all | --orphans")
}
