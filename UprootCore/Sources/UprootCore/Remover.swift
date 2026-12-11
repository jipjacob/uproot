import Foundation

public struct TrashedItem: Codable, Sendable, Hashable {
    public let original: URL
    /// Where it sits in the Trash. Nil when Finder moved it; then Finder's "Put Back" restores it.
    public let trashed: URL?
    public let category: Category
    public let size: Int64

    public init(original: URL, trashed: URL?, category: Category, size: Int64) {
        self.original = original
        self.trashed = trashed
        self.category = category
        self.size = size
    }
}

public struct RemovalRecord: Codable, Sendable, Identifiable, Hashable {
    public let id: UUID
    public let date: Date
    public let appName: String
    public let bundleID: String?
    public var items: [TrashedItem]

    public init(id: UUID = UUID(), date: Date = .now, appName: String, bundleID: String?, items: [TrashedItem]) {
        self.id = id
        self.date = date
        self.appName = appName
        self.bundleID = bundleID
        self.items = items
    }

    public var size: Int64 { items.reduce(0) { $0 + $1.size } }
}

public struct RemovalFailure: Sendable, Identifiable {
    public var id: URL { item.url }
    public let item: FoundItem
    public let message: String
    /// The system refused for lack of permission, as opposed to e.g. the file having vanished.
    public let isPermission: Bool

    public init(item: FoundItem, message: String, isPermission: Bool) {
        self.item = item
        self.message = message
        self.isPermission = isPermission
    }
}

public struct RemovalOutcome: Sendable {
    /// Nil when nothing was moved.
    public let record: RemovalRecord?
    public let failures: [RemovalFailure]

    public init(record: RemovalRecord?, failures: [RemovalFailure]) {
        self.record = record
        self.failures = failures
    }
}

/// Moves approved items to the Trash. There is no code path that deletes permanently.
public struct Remover: Sendable {
    public typealias Trash = @Sendable (URL) throws -> URL?
    private let trash: Trash
    private let policy: SafetyPolicy?

    /// With a `policy`, every item is checked again right before it is moved.
    public init(policy: SafetyPolicy? = nil, trash: @escaping Trash = Remover.systemTrash) {
        self.policy = policy
        self.trash = trash
    }

    public static let systemTrash: Trash = { url in
        var result: NSURL?
        try FileManager.default.trashItem(at: url, resultingItemURL: &result)
        return result as URL?
    }

    /// Moves items a normal user cannot move, e.g. by asking Finder, which prompts for a password.
    public typealias Elevated = @Sendable ([Approved]) async throws -> Void

    /// The application goes first: when it cannot be moved, its data stays where it is.
    /// Without `elevated`, items that need an administrator are attempted anyway and reported as failures.
    public func remove(_ items: [FoundItem], appName: String, bundleID: String?, elevated: Elevated? = nil) async -> RemovalOutcome {
        var trashed: [TrashedItem] = []
        var failures: [RemovalFailure] = []

        func attempt(_ candidates: [FoundItem]) async {
            let batch = candidates.filter { item in
                if policy?.stillApproves(item.approved) ?? true { return true }
                failures.append(RemovalFailure(item: item, message: "This item changed after the scan. Scan again.", isPermission: false))
                return false
            }
            var forElevation = elevated == nil ? [] : batch.filter(\.needsAdmin)
            for item in batch where elevated == nil || !item.needsAdmin {
                do {
                    let destination = try trash(item.url)
                    trashed.append(TrashedItem(original: item.url, trashed: destination, category: item.category, size: item.size))
                } catch {
                    if elevated != nil, Self.isPermission(error) {
                        forElevation.append(item)
                    } else {
                        failures.append(RemovalFailure(item: item, message: error.localizedDescription, isPermission: Self.isPermission(error)))
                    }
                }
            }
            // Finder gets only what nobody but an administrator can swap while its password prompt is open.
            forElevation = forElevation.filter { item in
                if Self.safeForFinder(item.url) { return true }
                failures.append(RemovalFailure(item: item, message: "Uproot doesn’t ask Finder to move links or items in folders other users can change. Remove it yourself if you are sure.", isPermission: false))
                return false
            }
            guard let elevated, !forElevation.isEmpty else { return }
            var message = ""
            do { try await elevated(forElevation.map(\.approved)) } catch { message = error.localizedDescription }
            // Trust the disk, not the helper's exit status: whatever is still there was not moved.
            for item in forElevation {
                // attributesOfItem looks at the item itself, so a link that points nowhere still counts as present.
                if (try? FileManager.default.attributesOfItem(atPath: item.url.path)) != nil {
                    failures.append(RemovalFailure(item: item, message: message, isPermission: true))
                } else {
                    trashed.append(TrashedItem(original: item.url, trashed: nil, category: item.category, size: item.size))
                }
            }
        }

        await attempt(items.filter { $0.category == .application })
        if failures.isEmpty { await attempt(items.filter { $0.category != .application }) }

        let record = trashed.isEmpty ? nil : RemovalRecord(appName: appName, bundleID: bundleID, items: trashed)
        return RemovalOutcome(record: record, failures: failures)
    }

    /// Not a link (Finder might act on what it points to), and in a folder that only root or this user can change.
    static func safeForFinder(_ url: URL) -> Bool {
        var item = stat(), parent = stat()
        guard lstat(url.path, &item) == 0, item.st_mode & S_IFMT != S_IFLNK,
              lstat(url.deletingLastPathComponent().path, &parent) == 0, parent.st_mode & S_IFMT == S_IFDIR else { return false }
        return parent.st_mode & S_IWOTH == 0 && (parent.st_uid == 0 || parent.st_uid == getuid())
    }

    static func isPermission(_ error: Error) -> Bool {
        let error = error as NSError
        if error.domain == NSCocoaErrorDomain, [NSFileWriteNoPermissionError, NSFileReadNoPermissionError].contains(error.code) { return true }
        if error.domain == NSPOSIXErrorDomain, [Int(EPERM), Int(EACCES)].contains(error.code) { return true }
        return (error.userInfo[NSUnderlyingErrorKey] as? Error).map(isPermission) ?? false
    }
}

public struct HistoryStore: Sendable {
    public let fileURL: URL

    public init(fileURL: URL) { self.fileURL = fileURL }

    public func load() -> [RemovalRecord] {
        guard let data = try? Data(contentsOf: fileURL) else { return [] }
        return (try? JSONDecoder().decode([RemovalRecord].self, from: data)) ?? []
    }

    public func save(_ records: [RemovalRecord]) throws {
        try FileManager.default.createDirectory(at: fileURL.deletingLastPathComponent(), withIntermediateDirectories: true)
        try JSONEncoder().encode(records).write(to: fileURL, options: .atomic)
    }
}

public struct Restorer: Sendable {
    public let policy: SafetyPolicy

    public init(policy: SafetyPolicy) { self.policy = policy }

    /// Moves items back from the Trash. Returns the items that could not be restored.
    /// The history file is treated as untrusted: the source must be in a Trash folder and the
    /// destination must be a place Uproot could have removed it from.
    public func restore(_ record: RemovalRecord) -> [TrashedItem] {
        let fm = FileManager.default
        return record.items.filter { item in
            guard let trashed = item.trashed, !trashed.pathComponents.contains(".."), policy.isInTrash(trashed),
                  fm.fileExists(atPath: trashed.path), !fm.fileExists(atPath: item.original.path),
                  policy.allowsRestore(to: item.original, isApplication: item.category == .application)
            else { return true }
            return (try? fm.moveItem(at: trashed, to: item.original)) == nil
        }
    }
}
