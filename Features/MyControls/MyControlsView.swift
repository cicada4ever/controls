import SwiftData
import SwiftUI

struct MyControlsView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    @Query(sort: \\ControlConfig.updatedAt, order: .reverse) private var controls: [ControlConfig]

    @Bindable var viewModel: ControlStoreViewModel
    @State private var controlToDelete: ControlConfig?
    @State private var isCreating = false
    @State private var isShowingSettings = false

    private var filtered: [ControlConfig] {
        viewModel.filteredControls(controls)
    }

    var body: some View {
        NavigationStack {
            Group {
                if controls.isEmpty {
                    ContentUnavailableView {
                        Label("Your controls", systemImage: "switch.2")
                    } description: {
                        Text("Create a control, then add it to Control Center from Apple's Control Gallery.")
                    } actions: {
                        Button("Create Control", systemImage: "plus") {
                            isCreating = true
                        }
                        .buttonStyle(.borderedProminent)
                    }
                } else if verticalSizeClass == .compact {
                    landscapeGrid
                } else {
                    portraitList
                }
            }
            .navigationTitle("Controls")
            .searchable(text: $viewModel.searchText, prompt: "Find a control")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        isShowingSettings = true
                    } label: {
                        Image(systemName: "gearshape")
                    }
                    .accessibilityLabel("Settings")
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        isCreating = true
                    } label: {
                        Image(systemName: "plus")
                    }
                    .accessibilityLabel("Create Control")
                }
            }
            .sheet(isPresented: $isShowingSettings) {
                SettingsView(viewModel: viewModel)
            }
            .sheet(isPresented: $isCreating) {
                ControlEditorView(existingControl: nil) {
                    viewModel.reloadControlCenter()
                }
            }
            .sheet(item: $viewModel.editorDraft) { control in
                ControlEditorView(existingControl: control) {
                    viewModel.reloadControlCenter()
                }
            }
            .confirmationDialog(
                "Delete Control?",
                isPresented: Binding(
                    get: { controlToDelete != nil },
                    set: { if !$0 { controlToDelete = nil } }
                ),
                titleVisibility: .visible
            ) {
                if let target = controlToDelete {
                    Button("Delete", role: .destructive) {
                        viewModel.delete(target, in: modelContext)
                        controlToDelete = nil
                    }
                }
                Button("Cancel", role: .cancel) { controlToDelete = nil }
            } message: {
                Text("Any Control Center instance pointing to this control will need to be reconfigured.")
            }
        }
    }

    private var portraitList: some View {
        List {
            ForEach(filtered) { control in
                controlRow(control)
            }
        }
        .overlay {
            if filtered.isEmpty && !viewModel.searchText.isEmpty {
                ContentUnavailableView.search(text: viewModel.searchText)
            }
        }
    }

    private var landscapeGrid: some View {
        ScrollView {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 260), spacing: 12)], spacing: 12) {
                ForEach(filtered) { control in
                    controlRow(control)
                        .padding(12)
                        .background(.background, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
            }
            .padding()
        }
    }

    private func controlRow(_ control: ControlConfig) -> some View {
        let icon = control.template == .toggle
            ? (control.isOn ? control.symbolName : control.offSymbolName)
            : control.symbolName

        return HStack(spacing: 12) {
            Button {
                viewModel.editorDraft = control
            } label: {
                HStack(spacing: 12) {
                    Image(systemName: icon)
                        .font(.title3)
                        .frame(width: 44, height: 44)
                        .background(.quaternary, in: Circle())
                        .accessibilityHidden(true)

                    VStack(alignment: .leading, spacing: 3) {
                        Text(control.name)
                            .font(.headline)
                            .foregroundStyle(.primary)
                        Text(control.template.displayName)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        if !control.lastStatusMessage.isEmpty {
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

            Button {
                Task { await viewModel.runNow(control, in: modelContext) }
            } label: {
                Image(systemName: control.template == .toggle
                    ? (control.isOn ? "checkmark.circle.fill" : "circle")
                    : "play.fill")
                    .font(.body.weight(.semibold))
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.borderless)
            .accessibilityLabel("Run \(control.name)")
        }
        .contextMenu {
            Button("Edit", systemImage: "pencil") { viewModel.editorDraft = control }
            Button("Duplicate", systemImage: "plus.square.on.square") {
                viewModel.duplicate(control, in: modelContext)
            }
            Button("Delete", systemImage: "trash", role: .destructive) {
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
