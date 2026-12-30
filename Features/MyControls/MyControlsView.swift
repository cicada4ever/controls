import SwiftData
import SwiftUI

struct MyControlsView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.scenePhase) private var scenePhase
    @Query(sort: \ControlConfig.updatedAt, order: .reverse) private var controls: [ControlConfig]

    @Bindable var viewModel: ControlStoreViewModel
    @Bindable var shortcutViewModel: ShortcutBridgeViewModel

    @State private var searchText = ""
    @State private var activeSheet: ActiveSheet?
    @State private var deleteTarget: DeleteTarget?

    private enum ActiveSheet: Identifiable {
        case actionEditor(ControlConfig?)
        case shortcutEditor(ShortcutProfile?)
        case setupGuide(ShortcutProfile?)

        var id: String {
            switch self {
            case .actionEditor(let control): "action-\(control?.id.uuidString ?? "new")"
            case .shortcutEditor(let profile): "shortcut-\(profile?.id.uuidString ?? "new")"
            case .setupGuide(let profile): "guide-\(profile?.id.uuidString ?? "all")"
            }
        }
    }

    private enum DeleteTarget {
        case action(ControlConfig)
        case shortcut(ShortcutProfile)
    }

    private struct ControlGroup: Identifiable {
        let name: String
        let tint: ControlTintOption
        let controls: [ControlConfig]
        var id: String { name }
    }

    private var visibleControls: [ControlConfig] {
        viewModel.filteredControls(controls)
    }

    private var controlGroups: [ControlGroup] {
        let grouped = Dictionary(grouping: visibleControls, by: \\.collectionName)
        let categories = ControlCategoryStore.load()
        let orderedNames = categories.map(\\.name)
        let extraNames = grouped.keys.filter { !orderedNames.contains($0) }.sorted()
        let names = orderedNames + extraNames

        return names.compactMap { name in
            guard let items = grouped[name], !items.isEmpty else { return nil }
            return ControlGroup(
                name: name,
                tint: categories.first { $0.name == name }?.tint ?? .gray,
                controls: items
            )
        }
    }

    var body: some View {
        NavigationStack {
            List {
                if !shortcutViewModel.notificationsEnabled {
                    notificationPermissionSection
                }

                if !shortcutViewModel.profiles.isEmpty {
                    Section("Apple Shortcuts") {
                        ForEach(shortcutViewModel.profiles) { profile in
                            shortcutRow(profile)
                        }
                    }
                }

                ForEach(controlGroups) { group in
                    Section {
                        ForEach(group.controls) { control in
                            actionRow(control)
                        }
                    } header: {
                        Label(group.name, systemImage: "tag.fill")
                            .foregroundStyle(group.tint.systemColor)
                    }
                }

                if shortcutViewModel.profiles.isEmpty && visibleControls.isEmpty {
                    if searchText.isEmpty {
                        emptyState
                    } else {
                        ContentUnavailableView.search(text: searchText)
                            .listRowSeparator(.hidden)
                    }
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle("Controls")
            .searchable(text: $searchText, prompt: "Search")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        activeSheet = .setupGuide(nil)
                    } label: {
                        Image(systemName: "questionmark.circle")
                    }
                    .accessibilityLabel("Shortcuts setup guide")
                }

                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Section("Create") {
                            Button("Shortcut Profile", systemImage: "command") {
                                activeSheet = .shortcutEditor(nil)
                            }
                            Button("Action Sequence", systemImage: "bolt") {
                                activeSheet = .actionEditor(nil)
                            }
                        }

                        Section("Quick Presets") {
                            Button("25-Minute Focus Timer", systemImage: "timer") {
                                addTimerPreset(name: "Focus Timer", minutes: 25)
                            }
                            Button("5-Minute Break Timer", systemImage: "timer") {
                                addTimerPreset(name: "Break Timer", minutes: 5)
                            }
                            Button("Stop Timer", systemImage: "stop.circle") {
                                addPreset(name: "Stop Timer", symbol: "stop.circle.fill", action: ConfiguredAction(kind: .stopTimer))
                            }
                            Button("Play / Pause Media", systemImage: "playpause.fill") {
                                addPreset(name: "Play / Pause", symbol: "playpause.fill", action: ConfiguredAction(kind: .mediaPlayPause))
                            }
                        }
                    } label: {
                        Image(systemName: "plus")
                    }
                    .accessibilityLabel("Create control or preset")
                }
            }
            .sheet(item: $activeSheet) { sheet in
                switch sheet {
                case .actionEditor(let control):
                    ControlEditorView(existingControl: control) {
                        viewModel.reloadControlCenter()
                    }
                case .shortcutEditor(let profile):
                    ShortcutEditorView(existing: profile) { savedProfile in
                        shortcutViewModel.save(savedProfile)
                    }
                case .setupGuide(let profile):
                    ShortcutSetupGuideView(profile: profile)
                }
            }
            .confirmationDialog(
                deleteDialogTitle,
                isPresented: Binding(
                    get: { deleteTarget != nil },
                    set: { if !$0 { deleteTarget = nil } }
                ),
                titleVisibility: .visible
            ) {
                switch deleteTarget {
                case .some(.action(let control)):
                    Button("Delete", role: .destructive) {
                        viewModel.delete(control, in: modelContext)
                        deleteTarget = nil
                    }
                case .some(.shortcut(let profile)):
                    Button("Delete", role: .destructive) {
                        shortcutViewModel.delete(profile)
                        deleteTarget = nil
                    }
                case .none:
                    EmptyView()
                }
                Button("Cancel", role: .cancel) { deleteTarget = nil }
            } message: {
                Text("This removes the saved item. Existing Control Center tiles may need to be configured again.")
            }
            .alert(
                "Couldn’t Complete Action",
                isPresented: Binding(
                    get: { viewModel.errorMessage != nil || shortcutViewModel.errorMessage != nil },
                    set: { isPresented in
                        if !isPresented {
                            viewModel.errorMessage = nil
                            shortcutViewModel.errorMessage = nil
                        }
                    }
                )
            ) {
                Button("OK", role: .cancel) {
                    viewModel.errorMessage = nil
                    shortcutViewModel.errorMessage = nil
                }
            } message: {
                Text(viewModel.errorMessage ?? shortcutViewModel.errorMessage ?? "")
            }
            .task {
                await shortcutViewModel.startMonitoring()
            }
            .onChange(of: searchText) { _, value in
                shortcutViewModel.searchText = value
                viewModel.searchText = value
            }
            .onChange(of: scenePhase) { _, phase in
                guard phase == .active else { return }
                shortcutViewModel.refresh()
                Task { await shortcutViewModel.refreshNotificationStatus() }
            }
        }
    }

    private var deleteDialogTitle: String {
        switch deleteTarget {
        case .some(.action(_)): "Delete Action?"
        case .some(.shortcut(_)): "Delete Shortcut Profile?"
        case .none: "Delete?"
        }
    }

    private var notificationPermissionSection: some View {
        Section {
            HStack(spacing: 12) {
                Label("Notifications", systemImage: "bell.badge")
                Spacer()
                Button("Allow") {
                    Task { await shortcutViewModel.requestNotificationPermission() }
                }
                .buttonStyle(.bordered)
            }
        } footer: {
            Text("Notifications are required for shortcut automations and timer alerts.")
        }
    }

    private var emptyState: some View {
        ContentUnavailableView {
            Label("No Controls Yet", systemImage: "command")
        } description: {
            Text("Add a shortcut profile, create an action sequence, or start with a timer preset.")
        } actions: {
            Button("Create Shortcut Profile") {
                activeSheet = .shortcutEditor(nil)
            }
            .buttonStyle(.borderedProminent)
        }
        .listRowSeparator(.hidden)
    }

    private func shortcutRow(_ profile: ShortcutProfile) -> some View {
        ControlListRow(
            title: profile.normalizedName,
            subtitle: profile.stateTitle.isEmpty ? profile.state.displayName : profile.stateTitle,
            symbolName: profile.activeSymbol,
            tint: profile.activeTint.systemColor,
            selectionAccessibilityHint: "Edit shortcut profile",
            menuAccessibilityLabel: "More options for \(profile.normalizedName)",
            onSelect: { activeSheet = .shortcutEditor(profile) },
            actionContent: {
                Button {
                    Task {
                        if profile.state == .running {
                            await shortcutViewModel.stop(profile)
                        } else {
                            await shortcutViewModel.run(profile)
                        }
                    }
                } label: {
                    Image(systemName: profile.state == .running ? "stop.fill" : "play.fill")
                        .font(.body.weight(.semibold))
                        .frame(minWidth: 44, minHeight: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.borderless)
                .accessibilityLabel(profile.state == .running ? "Stop \(profile.normalizedName)" : "Run \(profile.normalizedName)")
            },
            menuContent: {
                Button("Edit", systemImage: "pencil") {
                    activeSheet = .shortcutEditor(profile)
                }
                Button("Setup Guide", systemImage: "questionmark.circle") {
                    activeSheet = .setupGuide(profile)
                }
                Button("Duplicate", systemImage: "plus.square.on.square") {
                    shortcutViewModel.duplicate(profile)
                }
                Button("Reset State", systemImage: "arrow.counterclockwise") {
                    shortcutViewModel.resetState(profile)
                }
                Button("Delete", systemImage: "trash", role: .destructive) {
                    deleteTarget = .shortcut(profile)
                }
            }
        )
    }

    private func actionRow(_ control: ControlConfig) -> some View {
        let isRunning = viewModel.isRunning(control)
        let symbol = control.template == .toggle
            ? (control.isOn ? control.symbolName : control.offSymbolName)
            : control.symbolName

        return ControlListRow(
            title: control.name,
            subtitle: isRunning ? "Running" : (control.lastStatusMessage.isEmpty ? control.template.displayName : control.lastStatusMessage),
            symbolName: symbol,
            tint: control.tint.systemColor,
            selectionAccessibilityHint: "Edit action sequence",
            menuAccessibilityLabel: "More options for \(control.name)",
            onSelect: { activeSheet = .actionEditor(control) },
            actionContent: {
                Button {
                    Task { await viewModel.runNow(control, in: modelContext) }
                } label: {
                    Group {
                        if isRunning {
                            ProgressView()
                        } else {
                            Image(systemName: control.template == .toggle ? "switch.2" : "play.fill")
                                .font(.body.weight(.semibold))
                        }
                    }
                    .frame(minWidth: 36, minHeight: 36)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.borderless)
                .disabled(isRunning)
                .accessibilityLabel(isRunning ? "Running \(control.name)" : "Run \(control.name)")
            },
            menuContent: {
                Button("Edit", systemImage: "pencil") {
                    activeSheet = .actionEditor(control)
                }
                Button("Duplicate", systemImage: "plus.square.on.square") {
                    viewModel.duplicate(control, in: modelContext)
                }
                Button("Delete", systemImage: "trash", role: .destructive) {
                    deleteTarget = .action(control)
                }
            }
        )
    }

    private func addTimerPreset(name: String, minutes: Int) {
        let action = ConfiguredAction(
            kind: .startTimer,
            parameters: ["minutes": String(minutes), "label": name]
        )
        addPreset(name: name, symbol: "timer", action: action)
    }

    private func addPreset(name: String, symbol: String, action: ConfiguredAction) {
        let control = ControlConfig(
            name: name,
            template: .button,
            symbolName: symbol,
            statusLabel: action.kind == .startTimer ? "Start timer" : action.kind == .stopTimer ? "Stop timer" : "Run action",
            actions: [action]
        )
        modelContext.insert(control)
        viewModel.saveAndReload(modelContext)
    }
}

private struct ControlListRow<ActionContent: View, MenuContent: View>: View {
    let title: String
    let subtitle: String
    let symbolName: String
    let tint: Color
    let selectionAccessibilityHint: String
    let menuAccessibilityLabel: String
    let onSelect: () -> Void
    let actionContent: ActionContent
    let menuContent: MenuContent

    init(
        title: String,
        subtitle: String,
        symbolName: String,
        tint: Color,
        selectionAccessibilityHint: String,
        menuAccessibilityLabel: String,
        onSelect: @escaping () -> Void,
        @ViewBuilder actionContent: () -> ActionContent,
        @ViewBuilder menuContent: () -> MenuContent
    ) {
        self.title = title
        self.subtitle = subtitle
        self.symbolName = symbolName
        self.tint = tint
        self.selectionAccessibilityHint = selectionAccessibilityHint
        self.menuAccessibilityLabel = menuAccessibilityLabel
        self.onSelect = onSelect
        self.actionContent = actionContent()
        self.menuContent = menuContent()
    }

    var body: some View {
        HStack(spacing: 12) {
            Button(action: onSelect) {
                HStack(spacing: 12) {
                    Image(systemName: symbolName)
                        .font(.title3)
                        .symbolRenderingMode(.hierarchical)
                        .foregroundStyle(tint)
                        .frame(width: 30)

                    VStack(alignment: .leading, spacing: 3) {
                        Text(title)
                            .foregroundStyle(.primary)
                        Text(subtitle)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(nil)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer(minLength: 0)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityHint(selectionAccessibilityHint)

            actionContent

            Menu {
                menuContent
            } label: {
                Image(systemName: "ellipsis")
                    .frame(minWidth: 44, minHeight: 44)
                    .contentShape(Rectangle())
            }
            .accessibilityLabel(menuAccessibilityLabel)
        }
        .padding(.vertical, 3)
    }
}

#Preview("Controls") {
    if let container = try? SwiftDataStore.makePreviewContainer() {
        MyControlsView(
            viewModel: ControlStoreViewModel(),
            shortcutViewModel: ShortcutBridgeViewModel()
        )
        .modelContainer(container)
    }
}
