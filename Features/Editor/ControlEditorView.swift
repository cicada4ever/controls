import SwiftData
import SwiftUI

struct ControlEditorView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    let existingControl: ControlConfig?
    let onSave: () -> Void

    @State private var name: String = ""
    @State private var template: ControlTemplateKind = .button
    @State private var collectionName = "Uncategorized"
    @State private var categoryDefinitions = ControlCategoryStore.load()
    @State private var newCategoryName = ""
    @State private var newCategoryTint: ControlTintOption = .blue
    @State private var symbolName: String = "bolt.fill"
    @State private var offSymbolName: String = "bolt.slash.fill"
    @State private var statusLabel: String = ""
    @State private var onLabel: String = "On"
    @State private var offLabel: String = "Off"
    @State private var tint: ControlTintOption = .accent
    @State private var requiresUnlock: Bool = false
    @State private var confirmDestructive: Bool = false
    @State private var actions: [ConfiguredAction] = []
    @State private var actionSearchText = ""
    @State private var actionCategoryFilter = "all"

    @State private var activeSheet: EditorSheet?
    @State private var saveErrorMessage: String?
    @State private var actionStorageIsCorrupted = false

    private enum EditorSheet: String, Identifiable {
        case onSymbol
        case offSymbol
        case addAction
        case newCategory
        var id: String { rawValue }
    }

    private var hasMissingRequiredParameters: Bool {
        actions.contains { action in
            let definition = ActionRegistry.definition(for: action.kind)
            return definition.parameters.contains { parameter in
                guard parameter.isRequired else { return false }
                let value = action.parameters[parameter.key] ?? parameter.defaultValue
                return value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            }
        }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Template") {
                    Picker("Type", selection: $template) {
                        ForEach(ControlTemplateKind.allCases) { kind in
                            Label(kind.displayName, systemImage: kind.systemImage).tag(kind)
                        }
                    }
                    .pickerStyle(.segmented)
                }

                Section("Category") {
                    Picker("Collection", selection: $collectionName) {
                        ForEach(categoryDefinitions) { category in
                            Label(category.name, systemImage: "tag.fill")
                                .foregroundStyle(category.tint.systemColor)
                                .tag(category.name)
                        }
                    }
                    Button("Create Category", systemImage: "plus") {
                        newCategoryName = ""
                        newCategoryTint = .blue
                        activeSheet = .newCategory
                    }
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
                    .buttonStyle(.borderless)

                    if hasMissingRequiredParameters {
                        Label("Complete the required fields in each action before saving.", systemImage: "exclamationmark.circle")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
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
                        .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || actions.isEmpty || hasMissingRequiredParameters || actionStorageIsCorrupted)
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
                case .newCategory:
                    newCategorySheet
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

    private func parameterBinding(
        action: Binding<ConfiguredAction>,
        key: String,
        defaultValue: String
    ) -> Binding<String> {
        Binding(
            get: { action.wrappedValue.parameters[key] ?? defaultValue },
            set: { action.wrappedValue.parameters[key] = $0 }
        )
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
            TextField(
                "Run only if previous output equals",
                text: Binding(
                    get: { action.wrappedValue.runOnlyWhenOutputEquals ?? "" },
                    set: { value in
                        let cleaned = value.trimmingCharacters(in: .whitespacesAndNewlines)
                        action.wrappedValue.runOnlyWhenOutputEquals = cleaned.isEmpty ? nil : cleaned
                    }
                ),
                prompt: Text("Leave blank to always run")
            )
            .textFieldStyle(.roundedBorder)
            .accessibilityHint("Compares the previous action's output using an exact text match.")

            ForEach(def.parameters) { spec in
                if spec.key == "method" {
                    Picker(spec.label, selection: parameterBinding(action: action, key: spec.key, defaultValue: spec.defaultValue)) {
                        Text("GET").tag("GET")
                        Text("POST").tag("POST")
                        Text("PUT").tag("PUT")
                        Text("PATCH").tag("PATCH")
                        Text("DELETE").tag("DELETE")
                    }
                } else if spec.key == "direction" {
                    Picker(spec.label, selection: parameterBinding(action: action, key: spec.key, defaultValue: spec.defaultValue)) {
                        if action.wrappedValue.kind == .convertDistance {
                            Text("Kilometers to Miles").tag("kmToMi")
                            Text("Miles to Kilometers").tag("miToKm")
                        } else {
                            Text("Celsius to Fahrenheit").tag("cToF")
                            Text("Fahrenheit to Celsius").tag("fToC")
                        }
                    }
                } else if spec.key == "profileID" {
                    let profiles = ShortcutStateStore.shared.profiles()
                    Picker(spec.label, selection: parameterBinding(action: action, key: spec.key, defaultValue: spec.defaultValue)) {
                        Text("Choose a Shortcut Profile").tag("")
                        ForEach(profiles) { profile in
                            Text(profile.normalizedName).tag(profile.id.uuidString)
                        }
                    }
                } else if spec.key == "mode" && action.wrappedValue.kind == .triggerShortcutProfile {
                    Picker(spec.label, selection: parameterBinding(action: action, key: spec.key, defaultValue: spec.defaultValue)) {
                        Text("Start").tag("start")
                        Text("Stop").tag("stop")
                    }
                } else {
                    TextField(
                        spec.label,
                        text: parameterBinding(action: action, key: spec.key, defaultValue: spec.defaultValue),
                        prompt: Text(spec.placeholder)
                    )
                    .textFieldStyle(.roundedBorder)
                    .keyboardType(["minutes", "min", "max", "amount", "number", "percent", "places", "count", "value"].contains(spec.key) ? .decimalPad : .default)
                    .accessibilityLabel(spec.label)
                }
            }
            if let note = def.limitationNote {
                Text(note)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 4)
    }

    private var newCategorySheet: some View {
        NavigationStack {
            Form {
                TextField("Category Name", text: $newCategoryName)
                    .textInputAutocapitalization(.words)
                Picker("Color Tag", selection: $newCategoryTint) {
                    ForEach(ControlTintOption.allCases) { tint in
                        HStack {
                            Circle().fill(tint.systemColor).frame(width: 12, height: 12)
                            Text(tint.displayName)
                        }
                        .tag(tint)
                    }
                }
            }
            .navigationTitle("New Category")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { activeSheet = nil }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") { createCategory() }
                        .disabled(newCategoryName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }

    private func createCategory() {
        categoryDefinitions = ControlCategoryStore.add(name: newCategoryName, tint: newCategoryTint)
        let requestedName = newCategoryName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let createdCategory = categoryDefinitions.first(where: {
            $0.name.localizedCaseInsensitiveCompare(requestedName) == .orderedSame
        }) else {
            saveErrorMessage = "The category couldn't be saved. Existing category data may be unreadable and has been preserved."
            return
        }
        collectionName = createdCategory.name
        activeSheet = nil
    }

    private var filteredActionGroups: [(ActionCategory, [ActionDefinition])] {
        ActionRegistry.groupedByCategory().compactMap { category, definitions in
            guard actionCategoryFilter == "all" || actionCategoryFilter == category.rawValue else {
                return nil
            }
            let query = actionSearchText.trimmingCharacters(in: .whitespacesAndNewlines)
            let matches = definitions.filter { definition in
                query.isEmpty ||
                    definition.title.localizedCaseInsensitiveContains(query) ||
                    definition.summary.localizedCaseInsensitiveContains(query) ||
                    definition.category.displayName.localizedCaseInsensitiveContains(query)
            }
            return matches.isEmpty ? nil : (category, matches)
        }
    }

    private var addActionSheet: some View {
        NavigationStack {
            List {
                Section {
                    Picker("Category", selection: $actionCategoryFilter) {
                        Text("All Actions").tag("all")
                        ForEach(ActionCategory.allCases) { category in
                            Label(category.displayName, systemImage: category.systemImage)
                                .tag(category.rawValue)
                        }
                    }
                    .pickerStyle(.menu)
                }

                ForEach(filteredActionGroups, id: \.0) { category, items in
                    Section {
                        ForEach(items) { definition in
                            Button {
                                let defaults = Dictionary(
                                    uniqueKeysWithValues: definition.parameters.map { ($0.key, $0.defaultValue) }
                                )
                                actions.append(ConfiguredAction(kind: definition.kind, parameters: defaults))
                                actionSearchText = ""
                                activeSheet = nil
                            } label: {
                                HStack(alignment: .top, spacing: 12) {
                                    Image(systemName: definition.systemImage)
                                        .font(.title3)
                                        .foregroundStyle(categoryTint(category))
                                        .frame(width: 28)
                                    VStack(alignment: .leading, spacing: 3) {
                                        Text(definition.title)
                                            .foregroundStyle(.primary)
                                        Text(definition.summary)
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                            .lineLimit(2)
                                    }
                                    Spacer(minLength: 8)
                                    Text(definition.backgroundSupport.badgeText)
                                        .font(.caption2.weight(.medium))
                                        .foregroundStyle(.secondary)
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 4)
                                        .background(.quaternary, in: Capsule())
                                }
                                .contentShape(Rectangle())
                                .padding(.vertical, 3)
                            }
                            .buttonStyle(.plain)
                        }
                    } header: {
                        Label(category.displayName, systemImage: category.systemImage)
                            .foregroundStyle(categoryTint(category))
                    }
                }

                if filteredActionGroups.isEmpty {
                    ContentUnavailableView.search(text: actionSearchText)
                }
            }
            .searchable(text: $actionSearchText, prompt: "Search actions")
            .navigationTitle("Action Library")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { activeSheet = nil }
                }
            }
        }
    }

    private func categoryTint(_ category: ActionCategory) -> Color {
        switch category {
        case .device: .blue
        case .productivity: .orange
        case .clipboard: .teal
        case .text: .purple
        case .files: .brown
        case .media: .pink
        case .network: .cyan
        case .time: .indigo
        case .utilities: .mint
        case .logic: .green
        case .automation: .accentColor
        }
    }

    private func loadExisting() {
        guard let control = existingControl else { return }
        name = control.name
        collectionName = control.collectionName
        categoryDefinitions = ControlCategoryStore.load()
        template = control.template
        symbolName = control.symbolName
        offSymbolName = control.offSymbolName
        statusLabel = control.statusLabel
        onLabel = control.onLabel
        offLabel = control.offLabel
        tint = control.tint
        requiresUnlock = control.requiresUnlock
        confirmDestructive = control.confirmDestructive
        guard control.actionsAreReadable else {
            actionStorageIsCorrupted = true
            saveErrorMessage = "Saved action data could not be decoded. The original data has been preserved; saving this control is disabled to prevent data loss."
            return
        }
        actions = control.actions
    }

    private func save() {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty, !actions.isEmpty, !hasMissingRequiredParameters, !actionStorageIsCorrupted else { return }

        let originalSnapshot = existingControl.map { ControlConfigSnapshot(from: $0) }
        let originalUpdatedAt = existingControl?.updatedAt
        var insertedControl: ControlConfig?

        if let control = existingControl {
            control.name = trimmedName
            control.collectionName = collectionName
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
                collectionName: collectionName,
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
                control.collectionName = snapshot.collectionName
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
