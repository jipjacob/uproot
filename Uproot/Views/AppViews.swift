import SwiftUI
import UprootCore

extension AppSort {
    var title: LocalizedStringKey {
        switch self {
        case .name: "Name"
        case .size: "Size"
        case .lastUsed: "Last Used"
        }
    }
}

struct AppListView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        @Bindable var model = model
        List(model.visibleApps, selection: Binding(
            get: { model.selectedApp?.url },
            set: { if let url = $0, url != model.selectedApp?.url { model.selectApp(at: url) } })
        ) { app in
            AppRow(app: app, info: model.appInfo[app.url])
        }
        .searchable(text: $model.search, prompt: "Search apps")
        .overlay {
            if model.isLoadingApps && model.apps.isEmpty {
                ProgressView()
            } else if model.visibleApps.isEmpty && !model.search.isEmpty {
                ContentUnavailableView.search(text: model.search)
            }
        }
        .navigationTitle("Apps")
        .safeAreaInset(edge: .top, spacing: 0) {
            HStack {
                Text("\(model.visibleApps.count) apps")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Spacer()
                Menu {
                    Picker("Sort By", selection: $model.sort) {
                        ForEach(AppSort.allCases, id: \.self) { Text($0.title).tag($0) }
                    }
                    .pickerStyle(.inline)
                } label: {
                    Label(model.sort.title, systemImage: "arrow.up.arrow.down")
                }
                .menuStyle(.borderlessButton)
                .fixedSize()
                .help("Sort the app list")
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 6)
        }
    }
}

struct AppRow: View {
    let app: AppBundle
    let info: AppInfo?

    var body: some View {
        HStack(spacing: 10) {
            FileIcon(url: app.url, size: 32)
            VStack(alignment: .leading, spacing: 1) {
                Text(app.name).lineLimit(1)
                if let info {
                    Text(info.size, format: .byteCount(style: .file))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                }
            }
            Spacer(minLength: 4)
            if let lastUsed = info?.lastUsed {
                Text(lastUsed, format: .relative(presentation: .named, unitsStyle: .abbreviated))
                    .font(.caption)
                    .foregroundStyle(.tertiary)
                    .help("Last used")
            }
        }
        .padding(.vertical, 2)
    }
}

struct AppHeader: View {
    let app: AppBundle
    let info: AppInfo?

    var body: some View {
        HStack(spacing: 16) {
            FileIcon(url: app.url, size: 64)
            VStack(alignment: .leading, spacing: 3) {
                Text(app.name).font(.title2.bold())
                if let bundleID = app.bundleID {
                    Text(bundleID)
                        .font(.callout.monospaced())
                        .foregroundStyle(.secondary)
                        .textSelection(.enabled)
                }
                HStack(spacing: 6) {
                    if let version = app.version { Text("Version \(version)") }
                    if let lastUsed = info?.lastUsed {
                        Text("·")
                        Text("Last used \(lastUsed.formatted(.relative(presentation: .named)))")
                    }
                }
                .font(.callout)
                .foregroundStyle(.secondary)
            }
            Spacer()
        }
        .padding(.vertical, 6)
    }
}

struct AppDetailView: View {
    @Environment(AppModel.self) private var model
    @State private var isConfirming = false

    var body: some View {
        @Bindable var model = model
        content
            .toolbar {
                ToolbarItem {
                    Toggle(isOn: $model.thoroughSearch) {
                        Label("Thorough Search", systemImage: "scope")
                    }
                    .help("Also look in your home folder, plug-in folders, command-line tools and the installer’s file list")
                }
            }
    }

    @ViewBuilder private var content: some View {
        if let app = model.selectedApp {
            switch model.scan {
            case .idle, .scanning:
                VStack(spacing: 20) {
                    FileIcon(url: app.url, size: 96)
                    ProgressView("Looking for files that belong to \(app.name)…")
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            case .refused(let refusal):
                ContentUnavailableView {
                    Label(app.name, systemImage: "lock.shield")
                } description: {
                    Text(refusal.message)
                }
            case .found(let result):
                found(app, result)
            case .removed(let outcome):
                OutcomeView(name: app.name, outcome: outcome, hints: model.removedHints)
            }
        } else {
            ContentUnavailableView(
                "Choose an App", systemImage: "arrow.down.app",
                description: Text("Select an app in the list, or drag one from Finder into this window."))
        }
    }

    private func found(_ app: AppBundle, _ result: ScanResult) -> some View {
        @Bindable var model = model
        let selected = result.items.filter { model.checked.contains($0.url) }
        let running = model.runningInstance(of: app)
        let removesApp = selected.contains { $0.category == .application }
        return ItemsList(items: result.items, checked: $model.checked) {
            AppHeader(app: app, info: model.appInfo[app.url])
            if model.thoroughSearch {
                let extra = result.items.filter(\.fromThoroughSearch).count
                Notice(text: extra == 0
                       ? "Thorough search is on, but found nothing more for this app."
                       : "Thorough search is on and found \(extra) more items. They are marked Thorough Search and not ticked for you.",
                       symbol: "scope")
            }
            HintsView(appName: app.name, hints: result.hints)
            if let running {
                HStack {
                    Notice(text: "\(app.name) is open. Quit it before you remove it.", symbol: "exclamationmark.triangle.fill", tint: .orange)
                    Button("Quit \(app.name)") { running.terminate() }
                }
            }
            FullDiskAccessNotice(items: result.items)
            if result.otherCopyInstalled {
                Notice(text: "Another copy of this app is installed, so its settings and data stay on your Mac.")
            }
            if !Variant.canUseFinder, result.items.first?.category == .application, result.items[0].needsAdmin {
                HStack {
                    Notice(text: "\(app.name) was put in place by an installer and belongs to the system, so this version of Uproot can’t move it. Drag it to the Trash in Finder, which asks for your password. Uproot can remove everything else.",
                           symbol: "lock.fill")
                    Button("Show in Finder") { showInFinder([app.url]) }
                }
            }
            if !Variant.canUseFinder, result.items.contains(where: { $0.needsAdmin && $0.category != .application }) {
                Notice(text: "Items marked Administrator are outside your home folder. This version of Uproot can’t remove them; use Show in Finder to remove them yourself.", symbol: "lock.fill")
            }
        }
        .safeAreaInset(edge: .bottom) {
            ActionBar(count: selected.count, size: selected.reduce(0) { $0 + $1.size },
                      isDisabled: model.isWorking || (removesApp && running != nil)) { isConfirming = true }
        }
        .confirmationDialog(
            removesApp ? "Move \(app.name) and \(selected.count - 1) related items to the Trash?"
                       : "Move \(selected.count) items to the Trash?",
            isPresented: $isConfirming
        ) {
            Button("Move to Trash", role: .destructive) { Task { await model.uninstall() } }
            Button("Cancel", role: .cancel) {}
        } message: {
            let shared = Set(selected.compactMap(\.sharedWith))
            if shared.isEmpty {
                Text("Nothing is deleted permanently. You can put everything back from History until you empty the Trash.")
            } else {
                Text("Some selected items are also used by \(shared.sorted().joined(separator: ", ")), which may stop working. Nothing is deleted permanently; you can put everything back from History until you empty the Trash.")
            }
        }
    }
}
