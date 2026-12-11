import SwiftUI
import UprootCore

extension UprootCore.Category {
    var title: LocalizedStringKey {
        switch self {
        case .application: "Application"
        case .applicationSupport: "Application Support"
        case .caches: "Caches"
        case .preferences: "Preferences"
        case .containers: "Containers"
        case .savedState: "Saved State"
        case .webData: "Web Data"
        case .logs: "Logs and Crash Reports"
        case .launchItems: "Background Items"
        case .helperTools: "Helper Tools"
        case .receipts: "Installer Receipts"
        case .homeFiles: "Home and Shared Folders"
        case .plugins: "Plug-ins"
        case .commandLine: "Command-Line Tools"
        case .installedFiles: "Files Placed by the Installer"
        }
    }

    var symbol: String {
        switch self {
        case .application: "macwindow"
        case .applicationSupport: "folder"
        case .caches: "archivebox"
        case .preferences: "gearshape"
        case .containers: "shippingbox"
        case .savedState: "rectangle.on.rectangle"
        case .webData: "globe"
        case .logs: "doc.text"
        case .launchItems: "bolt"
        case .helperTools: "wrench.and.screwdriver"
        case .receipts: "list.clipboard"
        case .homeFiles: "house"
        case .plugins: "puzzlepiece.extension"
        case .commandLine: "terminal"
        case .installedFiles: "shippingbox.and.arrow.backward"
        }
    }
}

extension SafetyPolicy.Refusal {
    var message: LocalizedStringKey {
        switch self {
        case .appleApplication: "This app is part of macOS and can’t be removed."
        case .uprootItself: "Uproot can’t remove itself. Drag it to the Trash in Finder instead."
        case .insideAnotherBundle: "This app lives inside another app and can’t be removed on its own."
        case .outsideKnownLocations: "Uproot only removes apps from the Applications folder or your home folder. Move the app there first."
        case .notAnApplication, .invalidPath, .protectedName: "Uproot can’t remove this item."
        }
    }
}

extension URL {
    /// The path with the home folder shortened to "~".
    var displayPath: String {
        let home = Roots.realHome.path
        return path.hasPrefix(home + "/") ? "~" + path.dropFirst(home.count) : path
    }
}

func showInFinder(_ urls: [URL]) {
    NSWorkspace.shared.activateFileViewerSelecting(urls)
}

struct FileIcon: View {
    let url: URL
    var size: CGFloat = 20

    var body: some View {
        Image(nsImage: NSWorkspace.shared.icon(forFile: url.path))
            .resizable()
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }
}

struct Badge: View {
    let title: LocalizedStringKey
    let symbol: String

    var body: some View {
        Label(title, systemImage: symbol)
            .font(.caption)
            .padding(.horizontal, 7)
            .padding(.vertical, 2)
            .background(.quaternary, in: .capsule)
            .foregroundStyle(.secondary)
    }
}

struct Notice: View {
    let text: LocalizedStringKey
    var symbol = "info.circle.fill"
    var tint: Color = .secondary

    var body: some View {
        Label { Text(text) } icon: { Image(systemName: symbol).foregroundStyle(tint) }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(10)
            .background(.quaternary.opacity(0.5), in: .rect(cornerRadius: 10))
    }
}

struct ItemRow: View {
    let item: FoundItem
    @Binding var isOn: Bool

    private var isLocked: Bool { item.needsAdmin && !Variant.canUseFinder }

    var body: some View {
        HStack(spacing: 10) {
            Toggle(isOn: $isOn) { EmptyView() }
                .toggleStyle(.checkbox)
                .labelsHidden()
                .disabled(isLocked)
                .accessibilityLabel(Text(item.url.lastPathComponent))
            FileIcon(url: item.url)
            VStack(alignment: .leading, spacing: 1) {
                Text(item.url.lastPathComponent)
                    .lineLimit(1)
                    .truncationMode(.middle)
                Text(item.url.deletingLastPathComponent().displayPath)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .truncationMode(.head)
            }
            Spacer(minLength: 12)
            if item.fromThoroughSearch { Badge(title: "Thorough Search", symbol: "scope") }
            if item.needsAdmin { Badge(title: "Administrator", symbol: "lock.fill") }
            switch item.reason {
            case .appName: Badge(title: "Matched by name", symbol: "textformat")
            case .appGroup:
                if let other = item.sharedWith { Badge(title: "Shared with \(other)", symbol: "person.2") }
            case .contestedID: Badge(title: "Also matches another app", symbol: "questionmark.circle")
            default: EmptyView()
            }
            Text(item.size, format: .byteCount(style: .file))
                .monospacedDigit()
                .foregroundStyle(.secondary)
                .frame(minWidth: 70, alignment: .trailing)
        }
        .padding(.vertical, 2)
        .contextMenu {
            Button("Show in Finder") { showInFinder([item.url]) }
            Button("Copy Path") {
                NSPasteboard.general.clearContents()
                NSPasteboard.general.setString(item.url.path, forType: .string)
            }
        }
    }
}

/// What an app leaves that is not a file Uproot can move, with the place to remove it.
struct HintsView: View {
    let appName: String
    let hints: [Hint]
    var leftBackgroundItem = false

    private func openSettings(_ pane: String) {
        if let url = URL(string: "x-apple.systempreferences:\(pane)") { NSWorkspace.shared.open(url) }
    }

    var body: some View {
        ForEach(hints, id: \.self) { hint in
            HStack {
                switch hint {
                case .vpnConfiguration:
                    Notice(text: "\(appName) added a VPN or network filter configuration. Uproot can’t remove that; remove it in System Settings under VPN.", symbol: "network")
                    Button("Open VPN Settings") { openSettings("com.apple.NetworkExtensionSettingsUI.NESettingsUIExtension") }
                case .loginItem:
                    Notice(text: "\(appName) starts a helper when you log in. If it still shows after removal, switch it off under General › Login Items & Extensions.", symbol: "person.badge.clock")
                    Button("Open Login Items") { openSettings("com.apple.LoginItems-Settings.extension") }
                }
            }
        }
        if leftBackgroundItem {
            Notice(text: "A background item of \(appName) may keep running until you log out or restart your Mac.", symbol: "bolt")
        }
    }
}

/// Found items grouped by category, each with a checkbox.
struct ItemsList<Header: View>: View {
    let items: [FoundItem]
    @Binding var checked: Set<URL>
    @ViewBuilder var header: Header

    /// Items the user may tick: in the Mac App Store build, items that need an administrator are locked.
    private var selectable: [FoundItem] { items.filter { !($0.needsAdmin && !Variant.canUseFinder) } }

    private func binding(_ item: FoundItem) -> Binding<Bool> {
        Binding(get: { checked.contains(item.url) },
                set: { if $0 { checked.insert(item.url) } else { checked.remove(item.url) } })
    }

    private var groups: [(category: UprootCore.Category, items: [FoundItem])] {
        UprootCore.Category.allCases.compactMap { category in
            let matching = items.filter { $0.category == category }
            return matching.isEmpty ? nil : (category, matching)
        }
    }

    var body: some View {
        List {
            Section {
                header
                // One checkbox for all; it shows a dash when only some are ticked.
                if selectable.count > 1 {
                    Toggle(sources: selectable.map(binding), isOn: \.self) {
                        Text("Select All")
                    }
                    .toggleStyle(.checkbox)
                    .padding(.top, 4)
                }
            }
            .listRowSeparator(.hidden)
            ForEach(groups, id: \.category) { group in
                Section {
                    ForEach(group.items) { item in
                        ItemRow(item: item, isOn: binding(item))
                    }
                } header: {
                    HStack {
                        Label(group.category.title, systemImage: group.category.symbol)
                        Spacer()
                        Text(group.items.reduce(0) { $0 + $1.size }, format: .byteCount(style: .file))
                            .monospacedDigit()
                    }
                }
            }
        }
        .listStyle(.inset)
    }
}

/// Floating bar with the selection summary and the one destructive action.
struct ActionBar: View {
    let count: Int
    let size: Int64
    var isDisabled = false
    let action: () -> Void

    var body: some View {
        HStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 1) {
                Text("\(count) items selected")
                    .font(.headline)
                Text(size, format: .byteCount(style: .file))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }
            Spacer()
            Button(role: .destructive, action: action) {
                Label("Move to Trash", systemImage: "trash")
                    .padding(.horizontal, 6)
            }
            .buttonStyle(.borderedProminent)
            .tint(.red)
            .controlSize(.large)
            .disabled(count == 0 || isDisabled)
            .keyboardShortcut(.delete, modifiers: .command)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 12)
        .glassEffect(.regular, in: .rect(cornerRadius: 20))
        .padding(.horizontal, 16)
        .padding(.bottom, 12)
    }
}

/// What happened after a removal: what went to the Trash, what stayed and why.
struct OutcomeView: View {
    @Environment(AppModel.self) private var model
    let name: String
    let outcome: RemovalOutcome
    var hints: [Hint] = []

    private var removedApp: Bool { outcome.record?.items.contains { $0.category == .application } ?? false }
    private var appFailure: RemovalFailure? { outcome.failures.first { $0.item.category == .application } }
    private var containerRefused: Bool { outcome.failures.contains { $0.isPermission && $0.item.category == .containers } }

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                Image(systemName: outcome.record == nil ? "xmark.octagon.fill" : "checkmark.circle.fill")
                    .font(.system(size: 54))
                    .foregroundStyle(outcome.record == nil ? .red : .green)
                    .padding(.top, 40)
                if let record = outcome.record {
                    Text(removedApp ? "\(name) Is Uninstalled" : "Selected Files Removed")
                        .font(.title2.bold())
                    Text("\(record.items.count) items (\(record.size.formatted(.byteCount(style: .file)))) were moved to the Trash. You can put them back until you empty the Trash.")
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                    Button("Put Back") { Task { await model.restore(record) } }
                        .disabled(model.isWorking || !record.items.contains { $0.trashed != nil })
                    FinderPutBackNotice(record: record)
                } else {
                    Text("Nothing Was Removed")
                        .font(.title2.bold())
                }
                if !outcome.failures.isEmpty { failures }
                VStack(spacing: 8) {
                    HintsView(appName: name, hints: hints,
                              leftBackgroundItem: outcome.record?.items.contains { $0.category == .launchItems } ?? false)
                }
                .padding(.top, 8)
            }
            .frame(maxWidth: 560)
            .padding(24)
            .frame(maxWidth: .infinity)
        }
    }

    private var failures: some View {
        GroupBox {
            VStack(alignment: .leading, spacing: 10) {
                if let appFailure, appFailure.isPermission {
                    Text("macOS didn’t let Uproot move \(name). Allow Uproot under Privacy & Security › App Management in System Settings, then try again.")
                    Button("Open Privacy & Security Settings") {
                        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_AppBundles") {
                            NSWorkspace.shared.open(url)
                        }
                    }
                    Divider()
                }
                if containerRefused {
                    Text("macOS protects the data other apps keep in their containers. To remove these, give Uproot Full Disk Access under Privacy & Security in System Settings, then open Uproot again.")
                    Button("Open Full Disk Access Settings") { openFullDiskAccessSettings() }
                    Divider()
                }
                ForEach(outcome.failures) { failure in
                    HStack(alignment: .firstTextBaseline) {
                        VStack(alignment: .leading, spacing: 1) {
                            Text(failure.item.url.lastPathComponent).lineLimit(1).truncationMode(.middle)
                            Text(verbatim: Bundle.main.localizedString(forKey: failure.message, value: nil, table: nil))
                                .font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                        Button("Show in Finder") { showInFinder([failure.item.url]) }
                            .controlSize(.small)
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(6)
        } label: {
            Label("\(outcome.failures.count) items stayed where they were", systemImage: "exclamationmark.triangle.fill")
                .symbolRenderingMode(.multicolor)
        }
        .padding(.top, 8)
    }
}
