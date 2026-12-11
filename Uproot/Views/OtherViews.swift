import SwiftUI
import UprootCore

// MARK: Leftovers without an app

extension OrphanSort {
    var title: LocalizedStringKey {
        switch self {
        case .name: "Name"
        case .size: "Size"
        case .oldest: "Oldest First"
        }
    }
}

struct OrphanListView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        @Bindable var model = model
        Group {
            if let orphans = model.orphans {
                List(selection: $model.selectedOrphan) {
                    let gone = model.sorted(orphans.filter { !$0.vendorStillInstalled })
                    let related = model.sorted(orphans.filter(\.vendorStillInstalled))
                    if !gone.isEmpty {
                        Section("No App from This Developer") { ForEach(gone) { OrphanRow(group: $0) } }
                    }
                    if !related.isEmpty {
                        Section("Developer Still Has an App Installed") { ForEach(related) { OrphanRow(group: $0) } }
                    }
                }
                .overlay {
                    if orphans.isEmpty {
                        ContentUnavailableView("No Leftovers Found", systemImage: "checkmark.seal",
                                               description: Text("Every file Uproot recognises belongs to an installed app."))
                    }
                }
            } else {
                ContentUnavailableView {
                    Label("Find Leftovers", systemImage: "sparkle.magnifyingglass")
                } description: {
                    Text("Looks for files left behind by apps that are no longer on this Mac.")
                } actions: {
                    Button("Scan") { Task { await model.scanOrphans() } }
                        .disabled(model.isScanningOrphans || !model.access.isComplete)
                }
            }
        }
        .overlay { if model.isScanningOrphans { ProgressView().controlSize(.large) } }
        .safeAreaInset(edge: .top, spacing: 0) {
            if let orphans = model.orphans, !orphans.isEmpty {
                HStack {
                    Text("\(orphans.count) items · \(orphans.reduce(0) { $0 + $1.size }.formatted(.byteCount(style: .file)))")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Menu {
                        Picker("Sort By", selection: $model.orphanSort) {
                            ForEach(OrphanSort.allCases, id: \.self) { Text($0.title).tag($0) }
                        }
                        .pickerStyle(.inline)
                    } label: {
                        Label(model.orphanSort.title, systemImage: "arrow.up.arrow.down")
                    }
                    .menuStyle(.borderlessButton)
                    .fixedSize()
                    .help("Sort the list")
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 6)
            }
        }
        .navigationTitle("Leftovers")
        .toolbar {
            ToolbarItem {
                Button("Scan Again", systemImage: "arrow.clockwise") { Task { await model.scanOrphans() } }
                    .disabled(model.isScanningOrphans || model.orphans == nil)
                    .help("Scan again")
            }
        }
    }
}

struct OrphanRow: View {
    let group: OrphanGroup

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "shippingbox")
                .font(.title2)
                .foregroundStyle(.secondary)
                .frame(width: 32)
            VStack(alignment: .leading, spacing: 1) {
                Text(group.identifier).lineLimit(1).truncationMode(.middle)
                Text("\(group.items.count) items · \(group.size.formatted(.byteCount(style: .file)))")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                if let app = group.relatedApp {
                    Text("Developer of \(app)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }
            Spacer(minLength: 4)
            if let changed = group.lastChanged {
                Text(changed, format: .relative(presentation: .named, unitsStyle: .abbreviated))
                    .font(.caption)
                    .foregroundStyle(.tertiary)
                    .help("Last changed")
            }
        }
        .padding(.vertical, 2)
    }
}

struct OrphanDetailView: View {
    @Environment(AppModel.self) private var model
    @State private var isConfirming = false

    var body: some View {
        @Bindable var model = model
        if let group = model.selectedOrphanGroup {
            let selected = group.items.filter { model.checkedOrphans.contains($0.url) }
            ItemsList(items: group.items, checked: $model.checkedOrphans) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(group.identifier).font(.title2.bold()).textSelection(.enabled)
                    if let changed = group.lastChanged {
                        Text("Last changed \(changed.formatted(date: .long, time: .omitted))")
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(.vertical, 6)
                Notice(text: "Uproot found no app with this identifier. Nothing is selected for you: tick only what you are sure you no longer need.")
                FullDiskAccessNotice(items: group.items)
                if let app = group.relatedApp {
                    Notice(text: "\(app) is from the same developer and is still installed. These files may be left by an older version, or \(app) may still use them. A recent date above means they are in use.",
                           symbol: "exclamationmark.triangle.fill", tint: .orange)
                }
            }
            .safeAreaInset(edge: .bottom) {
                ActionBar(count: selected.count, size: selected.reduce(0) { $0 + $1.size }, isDisabled: model.isWorking) {
                    isConfirming = true
                }
            }
            .confirmationDialog("Move \(selected.count) items to the Trash?", isPresented: $isConfirming) {
                Button("Move to Trash", role: .destructive) { Task { await model.removeCheckedOrphans() } }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("Nothing is deleted permanently. You can put everything back from History until you empty the Trash.")
            }
        } else if let outcome = model.orphanOutcome {
            OutcomeView(name: outcome.record?.appName ?? "", outcome: outcome)
        } else {
            ContentUnavailableView("Leftovers", systemImage: "shippingbox",
                                   description: Text("Select an item in the list to see its files."))
        }
    }
}

// MARK: History

struct HistoryListView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        @Bindable var model = model
        List(model.history, selection: $model.selectedRecord) { record in
            VStack(alignment: .leading, spacing: 1) {
                Text(record.appName).lineLimit(1)
                Text("\(record.date.formatted(date: .abbreviated, time: .shortened)) · \(record.size.formatted(.byteCount(style: .file)))")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding(.vertical, 2)
        }
        .overlay {
            if model.history.isEmpty {
                ContentUnavailableView("No History", systemImage: "clock",
                                       description: Text("What you remove with Uproot is listed here, so you can put it back."))
            }
        }
        .navigationTitle("History")
    }
}

struct HistoryDetailView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        if let record = model.history.first(where: { $0.id == model.selectedRecord }) {
            List {
                Section {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(record.appName).font(.title2.bold())
                        Text("Removed \(record.date.formatted(date: .long, time: .shortened))")
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 6)
                    if let failed = model.restoreFailures[record.id] {
                        Notice(text: "\(failed) items could not be put back. They are no longer in the Trash, or something else now has their place.",
                               symbol: "exclamationmark.triangle.fill", tint: .orange)
                    }
                    FinderPutBackNotice(record: record)
                }
                .listRowSeparator(.hidden)
                Section("Moved to the Trash") {
                    ForEach(record.items, id: \.original) { item in
                        HStack(spacing: 10) {
                            Image(systemName: item.category.symbol)
                                .foregroundStyle(.secondary)
                                .frame(width: 20)
                            VStack(alignment: .leading, spacing: 1) {
                                Text(item.original.lastPathComponent).lineLimit(1).truncationMode(.middle)
                                Text(item.original.deletingLastPathComponent().displayPath)
                                    .font(.caption).foregroundStyle(.secondary).lineLimit(1).truncationMode(.head)
                            }
                            Spacer()
                            if item.trashed == nil { Badge(title: "Moved by Finder", symbol: "lock.fill") }
                            Text(item.size, format: .byteCount(style: .file))
                                .monospacedDigit().foregroundStyle(.secondary)
                        }
                        .padding(.vertical, 2)
                    }
                }
            }
            .listStyle(.inset)
            .safeAreaInset(edge: .bottom) {
                HStack {
                    Button("Remove from History") { model.forget(record) }
                        .help("Forgets this entry. The files stay in the Trash.")
                    Spacer()
                    Button("Put Back") { Task { await model.restore(record) } }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.large)
                        .disabled(model.isWorking || !record.items.contains { $0.trashed != nil })
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 12)
                .glassEffect(.regular, in: .rect(cornerRadius: 20))
                .padding(.horizontal, 16)
                .padding(.bottom, 12)
            }
        } else {
            ContentUnavailableView("History", systemImage: "clock.arrow.circlepath",
                                   description: Text("Select an entry to see what was removed."))
        }
    }
}

/// Items that needed an administrator were moved by Finder, which also remembers where they came from.
struct FinderPutBackNotice: View {
    @Environment(AppModel.self) private var model
    let record: RemovalRecord

    var body: some View {
        if record.items.contains(where: { $0.trashed == nil }) {
            HStack {
                Notice(text: "Items marked Moved by Finder needed an administrator. Put those back in the Trash itself: select them there and choose Put Back.",
                       symbol: "lock.fill")
                Button("Show Trash") { NSWorkspace.shared.open(model.roots.trash) }
            }
        }
    }
}

// MARK: Full Disk Access (direct-download build)

func openFullDiskAccessSettings() {
    if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_AllFiles") {
        NSWorkspace.shared.open(url)
    }
}

struct FullDiskAccessView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        VStack(spacing: 18) {
            Image(systemName: "externaldrive.badge.checkmark")
                .font(.system(size: 48))
                .foregroundStyle(.tint)
            Text("Give Uproot Full Disk Access")
                .font(.title2.bold())
            Text("macOS protects parts of your Library, such as the data other apps keep in their containers. With Full Disk Access Uproot can remove those too. Without it Uproot still works, but some leftovers stay behind. Uproot never removes anything without showing it to you first.")
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
            VStack(alignment: .leading, spacing: 8) {
                Label("Open Full Disk Access in System Settings.", systemImage: "1.circle")
                Label("Switch on Uproot in the list.", systemImage: "2.circle")
                Label("Quit Uproot and open it again.", systemImage: "3.circle")
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(14)
            .background(.quaternary.opacity(0.5), in: .rect(cornerRadius: 12))
            HStack {
                Button("Not Now") { model.skippedFullDiskAccess = true }
                Button("Open Full Disk Access Settings") { openFullDiskAccessSettings() }
                    .buttonStyle(.borderedProminent)
            }
            .controlSize(.large)
        }
        .frame(maxWidth: 460)
        .padding(32)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

/// Shown above a list that contains items macOS will refuse without Full Disk Access.
struct FullDiskAccessNotice: View {
    let items: [FoundItem]

    var body: some View {
        if Variant.lacksFullDiskAccess, items.contains(where: { $0.category == .containers }) {
            HStack {
                Notice(text: "macOS protects app containers. Without Full Disk Access they stay behind.", symbol: "lock.fill")
                Button("Open Full Disk Access Settings") { openFullDiskAccessSettings() }
            }
        }
    }
}

// MARK: Folder access (Mac App Store build)

struct AccessView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        VStack(spacing: 18) {
            Image(systemName: "folder.badge.questionmark")
                .font(.system(size: 48))
                .foregroundStyle(.tint)
            Text("Let Uproot Look for Leftovers")
                .font(.title2.bold())
            Text("Apps from the Mac App Store only see the folders you allow. Uproot reads these two to find what belongs to the app you choose, and never removes anything without showing it to you first.")
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
            VStack(spacing: 0) {
                ForEach(Access.Folder.allCases) { folder in
                    HStack(spacing: 12) {
                        FileIcon(url: folder.url, size: 32)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(folder == .library ? "Library" : "Applications").font(.headline)
                            Text(folder == .library ? "Settings, caches and data that apps leave behind"
                                                    : "The apps themselves")
                                .font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                        if model.access.granted.contains(folder) {
                            Image(systemName: "checkmark.circle.fill").foregroundStyle(.green).font(.title3)
                                .accessibilityLabel("Access granted")
                        } else {
                            Button("Grant Access…") { model.access.request(folder) }
                        }
                    }
                    .padding(12)
                    if folder != Access.Folder.allCases.last { Divider() }
                }
            }
            .background(.quaternary.opacity(0.5), in: .rect(cornerRadius: 12))
            if model.access.wrongChoice != nil {
                Text("That folder doesn’t contain what Uproot needs. Open the panel again and click Grant Access without choosing another folder.")
                    .font(.callout)
                    .foregroundStyle(.red)
                    .multilineTextAlignment(.center)
            }
        }
        .frame(maxWidth: 460)
        .padding(32)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
