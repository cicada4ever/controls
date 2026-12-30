import SwiftData
import SwiftUI

struct ControlEditorView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    let existingControl: ControlConfig?
    let onSave: () -> Void

    @State private var name: String = ""
    @State private var template: ControlTemplateKind = .button
    @State private var symbolName: String = "bolt.fill"
    @State private var offSymbolName: String = "bolt.slash.fill"
    @State private var statusLabel: String = ""
    @State private var onLabel: String = "On"
    @State private var offLabel: String = "Off"
    @State private var tint: ControlTintOption = .accent
    @State private var requiresUnlock: Bool = false
    @State private var confirmDestructive: Bool = false
    @State private var actions: [ConfiguredAction] = []

    @State private var activeSheet: EditorSheet?
    @State private var saveErrorMessage: String?

    private enum EditorSheet: String, Identifiable {
        case onSymbol
        case offSymbol
        case addAction
        var id: String { rawValue }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Preview") {
                    previewTile
                        .frame(maxWidth: .infinity, alignment: .center)
                        .listRowBackground(Color.clear)
                }

                Section("Template") {
                    Picker("Type", selection: $template) {
                        ForEach(ControlTemplateKind.allCases) { kind in
                            Label(kind.displayName, systemImage: kind.systemImage).tag(kind)
                        }
                    }
                    .pickerStyle(.segmented)
                }

                Section("Appearance") {
                    TextField("Control Name", text: $name)

                    Button {
                        activeSheet = .onSymbol
                    } label: {
                        LabeledContent(template == .toggle ? "On Symbol" : "Symbol") {
                            Image(systemName: symbolName)
                                .symbolRenderingMode(.hierarchical)
                                .foregroundStyle(tint.systemColor)
                                .padding(6)
                                .glassEffect(LiquidGlassMaterial.regular, in: .rect(cornerRadius: 10))
                        }
                    }

                    if template == .button {
                        TextField("Status Subtitle (optional)", text: $statusLabel)
                    } else {
                        Button {
                            activeSheet = .offSymbol
                        } label: {
                            LabeledContent("Off Symbol") {
                                Image(systemName: offSymbolName)
                                    .symbolRenderingMode(.hierarchical)
                                    .foregroundStyle(.secondary)
                                    .padding(6)
                                    .glassEffect(LiquidGlassMaterial.regular, in: .rect(cornerRadius: 10))
                            }
                        }
                        TextField("On Label", text: $onLabel)
                        TextField("Off Label", text: $offLabel)
                    }

                    Picker("Tint", selection: $tint) {
                        ForEach(ControlTintOption.allCases) { option in
                            HStack {
                                Circle().fill(option.systemColor).frame(width: 12, height: 12)
                                Text(option.displayName)
                            }
                            .tag(option)
                        }
                    }
                }

                Section("Actions") {
                    if actions.isEmpty {
                        Text("Add at least one action to run when this control is tapped.")
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach($actions) { $action in
                            actionEditorRow(action: $action)
                        }
                        .onDelete { offsets in
                            actions.remove(atOffsets: offsets)
                        }
                        .onMove { source, destination in
                            actions.move(fromOffsets: source, toOffset: destination)
                        }
                    }

                    Button("Add Action", systemImage: "plus.circle") {
                        activeSheet = .addAction
                    }
                    .buttonStyle(.glass)
                }

                Section("Security") {
                    Toggle("Confirm Before Running", isOn: $requiresUnlock)
                    Text("Shows a system confirmation before running. It does not guarantee Face ID or Touch ID authentication.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Toggle("Confirm Destructive Steps", isOn: $confirmDestructive)
                }
            }
            .navigationTitle(existingControl == nil ? "New Control" : "Edit Control")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { save() }
                        .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || actions.isEmpty)
                }
            }
            .onAppear(perform: loadExisting)
            .sheet(item: $activeSheet) { sheet in
                switch sheet {
                case .onSymbol:
                    SFSymbolPickerView(selectedSymbol: $symbolName)
                case .offSymbol:
                    SFSymbolPickerView(selectedSymbol: $offSymbolName)
                case .addAction:
                    addActionSheet
                }
            }
            .alert("Couldn't Save Control", isPresented: Binding(
                get: { saveErrorMessage != nil },
                set: { if !$0 { saveErrorMessage = nil } }
            )) {
                Button("OK", role: .cancel) { saveErrorMessage = nil }
            } message: {
                Text(saveErrorMessage ?? "")
            }
        }
    }

    private var previewTile: some View {
        GlassEffectContainer(spacing: 16) {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Image(systemName: symbolName)
                        .font(.title2.weight(.semibold))
                        .symbolRenderingMode(.hierarchical)
                        .foregroundStyle(tint.systemColor)
                    Spacer()
                    if template == .toggle {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundStyle(tint.systemColor)
                    }
                }
                Spacer(minLength: 0)
                Text(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "Untitled Control" : name)
                    .font(.headline)
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                Text(template == .toggle
                     ? onLabel
                     : (statusLabel.isEmpty ? template.displayName : statusLabel))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            .padding(14)
            .frame(width: 168, height: 128, alignment: .topLeading)
            .glassEffect(LiquidGlassMaterial.interactive, in: .rect(cornerRadius: 22))
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Control preview")
    }

    private func actionEditorRow(action: Binding<ConfiguredAction>) -> some View {
        let def = ActionRegistry.definition(for: action.wrappedValue.kind)
        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                Label(def.title, systemImage: def.systemImage)
                    .font(.headline)
                Spacer()
                Text(def.backgroundSupport.badgeText)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            if template == .toggle {
                Picker("Run When", selection: Binding(
                    get: { action.wrappedValue.runOnlyWhenStateMatches.map { $0 ? 1 : 2 } ?? 0 },
                    set: { value in
                        action.wrappedValue.runOnlyWhenStateMatches = value == 0 ? nil : (value == 1)
                    }
                )) {
                    Text("Always").tag(0)
                    Text("Turning On").tag(1)
                    Text("Turning Off").tag(2)
                }
                .pickerStyle(.segmented)
            }
            ForEach(def.parameters) { spec in
                TextField(
                    spec.label,
                    text: Binding(
                        get: { action.wrappedValue.parameters[spec.key] ?? spec.defaultValue },
                        set: { action.wrappedValue.parameters[spec.key] = $0 }
                    )
                )
                .textFieldStyle(.roundedBorder)
            }
            if let note = def.limitationNote {
                Text(note)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 4)
    }

    private var addActionSheet: some View {
        NavigationStack {
            List {
                ForEach(ActionRegistry.groupedByCategory(), id: \.0) { category, items in
                    Section(category.displayName) {
                        ForEach(items) { def in
                            Button {
                                var defaults: [String: String] = [:]
                                for p in def.parameters { defaults[p.key] = p.defaultValue }
                                actions.append(ConfiguredAction(kind: def.kind, parameters: defaults))
                                activeSheet = nil
                            } label: {
                                Label(def.title, systemImage: def.systemImage)
                            }
                        }
                    }
                }
            }
            .navigationTitle("Add Action")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { activeSheet = nil }
                }
            }
        }
    }

    private func loadExisting() {
        guard let control = existingControl else { return }
        name = control.name
        template = control.template
        symbolName = control.symbolName
        offSymbolName = control.offSymbolName
        statusLabel = control.statusLabel
        onLabel = control.onLabel
        offLabel = control.offLabel
        tint = control.tint
        requiresUnlock = control.requiresUnlock
        confirmDestructive = control.confirmDestructive
        actions = control.actions
    }

    private func save() {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty, !actions.isEmpty else { return }

        let originalSnapshot = existingControl.map { ControlConfigSnapshot(from: $0) }
        let originalUpdatedAt = existingControl?.updatedAt
        var insertedControl: ControlConfig?

        if let control = existingControl {
            control.name = trimmedName
            control.template = template
            control.symbolName = symbolName
            control.offSymbolName = offSymbolName
            control.statusLabel = statusLabel
            control.onLabel = onLabel
            control.offLabel = offLabel
            control.tint = tint
            control.requiresUnlock = requiresUnlock
            control.confirmDestructive = confirmDestructive
            control.actions = actions
            control.updatedAt = .now
        } else {
            let newControl = ControlConfig(
                name: trimmedName,
                template: template,
                symbolName: symbolName,
                offSymbolName: offSymbolName,
                statusLabel: statusLabel,
                onLabel: onLabel,
                offLabel: offLabel,
                tint: tint,
                requiresUnlock: requiresUnlock,
                confirmDestructive: confirmDestructive,
                actions: actions
            )
            insertedControl = newControl
            modelContext.insert(newControl)
        }

        do {
            try modelContext.save()
            onSave()
            dismiss()
        } catch {
            if let control = existingControl, let snapshot = originalSnapshot {
                control.name = snapshot.name
                control.template = snapshot.template
                control.symbolName = snapshot.symbolName
                control.offSymbolName = snapshot.offSymbolName
                control.statusLabel = snapshot.statusLabel
                control.onLabel = snapshot.onLabel
                control.offLabel = snapshot.offLabel
                control.actionHint = snapshot.actionHint
                control.tint = snapshot.tint
                control.isOn = snapshot.isOn
                control.requiresUnlock = snapshot.requiresUnlock
                control.confirmDestructive = snapshot.confirmDestructive
                control.lastStatusMessage = snapshot.lastStatusMessage
                control.lastRunAt = snapshot.lastRunAt
                control.actions = snapshot.actions
                if let originalUpdatedAt {
                    control.updatedAt = originalUpdatedAt
                }
            }

            if let insertedControl {
                modelContext.delete(insertedControl)
            }

            saveErrorMessage = error.localizedDescription
        }
    }
}
