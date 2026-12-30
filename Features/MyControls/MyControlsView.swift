import SwiftData
import SwiftUI

struct MyControlsView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Query(sort: \ControlConfig.updatedAt, order: .reverse) private var controls: [ControlConfig]

    @Bindable var viewModel: ControlStoreViewModel
    @State private var controlToDelete: ControlConfig?
    @State private var activeSheet: ControlSheet?
    @State private var kindFilter: ControlKindFilter = .all
    @Namespace private var glassNamespace

    private enum ControlSheet: Identifiable {
        case settings
        case create
        case edit(ControlConfig)

        var id: String {
            switch self {
            case .settings: "settings"
            case .create: "create"
            case .edit(let control): "edit-\(control.id.uuidString)"
            }
        }
    }

    private enum ControlKindFilter: String, CaseIterable, Identifiable {
        case all
        case buttons
        case toggles

        var id: String { rawValue }

        var displayName: String {
            switch self {
            case .all: String(localized: "All")
            case .buttons: String(localized: "Buttons")
            case .toggles: String(localized: "Toggles")
            }
        }
    }

    private var filtered: [ControlConfig] {
        viewModel.filteredControls(controls).filter { control in
            switch kindFilter {
            case .all: true
            case .buttons: control.template == .button
            case .toggles: control.template == .toggle
            }
        }
    }

    private var pinnedControls: [ControlConfig] {
        Array(controls.prefix(4))
    }

    var body: some View {
        NavigationStack {
            Group {
                if controls.isEmpty {
                    emptyState
                } else {
                    controlsContent
                }
            }
            .navigationTitle(String(localized: "Controls"))
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        activeSheet = .settings
                    } label: {
                        Image(systemName: "gearshape")
                    }
                    .accessibilityLabel(String(localized: "Settings"))
                }
                ToolbarSpacer(.fixed, placement: .topBarTrailing)
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        activeSheet = .create
                    } label: {
                        Image(systemName: "plus")
                    }
                    .accessibilityLabel(String(localized: "Create Control"))
                }
            }
            .sheet(item: $activeSheet) { sheet in
                switch sheet {
                case .settings:
                    SettingsView(viewModel: viewModel, shortcutViewModel: nil)
                case .create:
                    ControlEditorView(existingControl: nil) {
                        viewModel.reloadControlCenter()
                    }
                case .edit(let control):
                    ControlEditorView(existingControl: control) {
                        viewModel.reloadControlCenter()
                    }
                }
            }
            .confirmationDialog(
                String(localized: "Delete Control?"),
                isPresented: Binding(
                    get: { controlToDelete != nil },
                    set: { if !$0 { controlToDelete = nil } }
                ),
                titleVisibility: .visible
            ) {
                if let target = controlToDelete {
                    Button(String(localized: "Delete"), role: .destructive) {
                        viewModel.delete(target, in: modelContext)
                        controlToDelete = nil
                    }
                }
                Button(String(localized: "Cancel"), role: .cancel) { controlToDelete = nil }
            } message: {
                Text(String(localized: "Any Control Center instance pointing to this control will need to be reconfigured."))
            }
        }
    }

    private var emptyState: some View {
        ContentUnavailableView {
            Label(String(localized: "Your controls"), systemImage: "switch.2")
        } description: {
            Text(String(localized: "Create a button or toggle, run it here, and add it to Control Center. You can also connect Apple Shortcuts on the Shortcuts tab."))
        } actions: {
            Button(String(localized: "Create Control")) { activeSheet = .create }
                .buttonStyle(.glassProminent)
        }
    }

    private var controlsContent: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                pinnedStrip

                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text(String(localized: "All Controls"))
                            .font(.headline)
                        Spacer()
                        Picker(String(localized: "Filter"), selection: $kindFilter) {
                            ForEach(ControlKindFilter.allCases) { filter in
                                Text(filter.displayName).tag(filter)
                            }
                        }
                        .pickerStyle(.segmented)
                        .labelsHidden()
                        .frame(maxWidth: 250)
                    }

                    if horizontalSizeClass == .regular {
                        LazyVGrid(
                            columns: [GridItem(.adaptive(minimum: 300), spacing: 12)],
                            spacing: 12
                        ) {
                            ForEach(filtered) { control in
                                controlRow(control)
                            }
                        }
                    } else {
                        LazyVStack(spacing: 10) {
                            ForEach(filtered) { control in
                                controlRow(control)
                            }
                        }
                    }

                    if filtered.isEmpty && !viewModel.searchText.isEmpty {
                        ContentUnavailableView.search(text: viewModel.searchText)
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 16)
            .frame(maxWidth: 900)
            .frame(maxWidth: .infinity)
        }
        .searchable(text: $viewModel.searchText, prompt: String(localized: "Find a control"))
    }

    /// Primary interactive layer: real Liquid Glass tiles that blend and morph
    /// inside a single GlassEffectContainer.
    private var pinnedStrip: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(String(localized: "Pinned"))
                .font(.headline)
            ScrollView(.horizontal, showsIndicators: false) {
                GlassEffectContainer(spacing: 12) {
                    HStack(spacing: 14) {
                        ForEach(pinnedControls) { control in
                            pinnedTile(control)
                        }
                    }
                    .padding(.vertical, 4)
                }
            }
            .scrollClipDisabled()
        }
    }

    private func pinnedTile(_ control: ControlConfig) -> some View {
        let icon = activeSymbol(for: control)
        let isRunning = viewModel.isRunning(control)
        return Button {
            Task { await viewModel.runNow(control, in: modelContext) }
        } label: {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Image(systemName: icon)
                        .font(.title2.weight(.semibold))
                        .symbolRenderingMode(.hierarchical)
                        .foregroundStyle(control.tint.systemColor)
                    Spacer()
                    if isRunning {
                        ProgressView()
                            .controlSize(.small)
                    } else if control.template == .toggle {
                        Image(systemName: control.isOn ? "checkmark.circle.fill" : "circle")
                            .foregroundStyle(control.isOn ? control.tint.systemColor : .secondary)
                    }
                }
                Spacer(minLength: 0)
                Text(control.name)
                    .font(.headline)
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                Text(control.template == .toggle
                     ? (control.isOn ? control.onLabel : control.offLabel)
                     : (control.statusLabel.isEmpty ? control.template.displayName : control.statusLabel))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            .padding(14)
            .frame(width: 152, height: 128, alignment: .topLeading)
        }
        .buttonStyle(.plain)
        .glassEffect(LiquidGlassMaterial.interactive, in: .rect(cornerRadius: 22))
        .glassEffectID(control.id, in: glassNamespace)
        .disabled(isRunning)
        .contextMenu {
            Button(String(localized: "Edit"), systemImage: "pencil") { activeSheet = .edit(control) }
            Button(String(localized: "Duplicate"), systemImage: "plus.square.on.square") {
                viewModel.duplicate(control, in: modelContext)
            }
            Button(String(localized: "Delete"), systemImage: "trash", role: .destructive) {
                controlToDelete = control
            }
        }
        .accessibilityLabel("\(String(localized: "Run")) \(control.name)")
    }

    private func activeSymbol(for control: ControlConfig) -> String {
        control.template == .toggle
            ? (control.isOn ? control.symbolName : control.offSymbolName)
            : control.symbolName
    }

    private func controlRow(_ control: ControlConfig) -> some View {
        let icon = activeSymbol(for: control)
        let isRunning = viewModel.isRunning(control)

        return HStack(spacing: 12) {
            Button {
                activeSheet = .edit(control)
            } label: {
                HStack(spacing: 12) {
                    Image(systemName: icon)
                        .font(.title3)
                        .symbolRenderingMode(.hierarchical)
                        .foregroundStyle(control.tint.systemColor)
                        .frame(width: 44, height: 44)
                        .background(control.tint.systemColor.opacity(0.14), in: Circle())
                        .accessibilityHidden(true)

                    VStack(alignment: .leading, spacing: 3) {
                        Text(control.name)
                            .font(.headline)
                            .foregroundStyle(.primary)
                        Text(control.template.displayName)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        if isRunning {
                            Label(String(localized: "Running"), systemImage: "arrow.triangle.2.circlepath")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        } else if !control.lastStatusMessage.isEmpty {
                            Text(control.lastStatusMessage)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                        }
                    }
                    Spacer(minLength: 8)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityHint(String(localized: "Opens this control's settings"))

            Button {
                Task { await viewModel.runNow(control, in: modelContext) }
            } label: {
                Group {
                    if isRunning {
                        ProgressView()
                    } else {
                        Image(systemName: control.template == .toggle
                            ? (control.isOn ? "checkmark.circle.fill" : "circle")
                            : "play.fill")
                            .font(.body.weight(.semibold))
                    }
                }
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
            }
            .buttonStyle(.glass)
            .disabled(isRunning)
            .accessibilityLabel(isRunning
                ? "\(String(localized: "Running")) \(control.name)"
                : "\(String(localized: "Run")) \(control.name)")
        }
        .padding(.vertical, 8)
        .padding(.horizontal, 12)
        .background(.regularMaterial, in: .rect(cornerRadius: 18, style: .continuous))
        .contextMenu {
            Button(String(localized: "Edit"), systemImage: "pencil") { activeSheet = .edit(control) }
            Button(String(localized: "Duplicate"), systemImage: "plus.square.on.square") {
                viewModel.duplicate(control, in: modelContext)
            }
            Button(String(localized: "Delete"), systemImage: "trash", role: .destructive) {
                controlToDelete = control
            }
        }
    }
}

#Preview("Populated") {
    if let container = try? SwiftDataStore.makePreviewContainer() {
        MyControlsView(viewModel: ControlStoreViewModel())
            .modelContainer(container)
    }
}
