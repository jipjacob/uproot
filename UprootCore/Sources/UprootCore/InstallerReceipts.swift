import Foundation

public enum InstallerReceipts {
    /// The files and links an installer receipt (.bom) put on disk, as absolute paths.
    /// This is the one place the package runs another program: Apple's read-only `lsbom`, with fixed options.
    public static let files: @Sendable (URL) -> [String] = { bom in
        let plist = bom.deletingPathExtension().appendingPathExtension("plist")
        let info = (try? Data(contentsOf: plist)).flatMap { try? PropertyListSerialization.propertyList(from: $0, format: nil) } as? [String: Any]
        let prefix = ((info?["InstallPrefixPath"] as? String) ?? "").trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        let root = prefix.isEmpty ? "" : "/" + prefix

        let process = Process()
        process.executableURL = URL(filePath: "/usr/bin/lsbom")
        process.arguments = ["-s", "-f", "-l", bom.path]
        let output = Pipe()
        process.standardOutput = output
        process.standardError = FileHandle.nullDevice
        guard (try? process.run()) != nil else { return [] }
        let data = output.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        return String(decoding: data, as: UTF8.self).split(whereSeparator: \.isNewline).map { line in
            root + "/" + (line.hasPrefix("./") ? line.dropFirst(2) : line)
        }
    }
}
