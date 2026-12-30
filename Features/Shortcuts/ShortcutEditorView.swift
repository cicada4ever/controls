import SwiftUI
import UIKit

struct ShortcutEditorView: View {
    @Environment(\.dismiss) private var dismiss

    let existing: ShortcutProfile?
    let onSave: (ShortcutProfile) -> Void

    @State private var name: String = ""
    @State private var shortcutName: String = ""
    @State private var token: String = ShortcutProfile.makeToken()
    @State private var symbolName: String = "command"
    @State private var activeSymbolName: String = "checkmark.circle.fill"
    @State private var idleTint: ShortcutTint = .accent
    @State private var requiresAuthentication: Bool = false
    @State private var sizeMode: ShortcutDisplaySize = .automatic
    @State private var activeSymbolPicker = false
    @State private var idleSymbolPicker = false

    private var previewProfile: ShortcutProfile {
        var profile = existing ?? ShortcutProfile(name: name)
        profile.name = name
        profile.shortcutName = shortcutName
        profile.token = token
        profile.symbolName = symbolName
        profile.activeSymbolName = activeSymbolName
        profile.idleTint = idleTint
        profile.requiresAuthentication = requiresAuthentication
        profile.sizeMode = sizeMode
        return profile
    }

    private var canSave: Bool {
        !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    ShortcutControlPreview(profile: previewProfile, sizeMode: sizeMode)
                        .frame(maxWidth: .infinity, minHeight: 220)
                } header: {
                    Text(String(localized: "Control Preview"))
                } footer: {
                    Text(String(localized: "The control adapts its symbol and status text to the live state at every Control Center tile size."))
                }

                Section(String(localized: "Identity")) {
                    TextField(String(localized: "Control Name"), text: $name)
                    TextField(String(localized: "Apple Shortcut Name (optional)"), text: $shortcutName)
                    LabeledContent(String(localized: "Trigger Token")) {
                        HStack(spacing: 6) {
                            Text(token)
                                .monospaced()
                                .font(.caption)
                                .lineLimit(1)
                            Button {
                                UIPasteboard.general.string = token
                            } label: {
                                Image(systemName: "doc.on.clipboard")
                            }
                            .buttonStyle(.borderless)
                            .accessibilityLabel(String(localized: "Copy Trigger Token"))
                            Button {
                                token = ShortcutStateStore.shared.makeUniqueToken()
                            } label: {
                                Image(systemName: "arrow.clockwise")
                            }
                            .buttonStyle(.borderless)
                            .accessibilityLabel(String(localized: "Regenerate Trigger Token"))
                        }
                    }
                }

                Section(String(localized: "Appearance")) {
                    Button {
                        idleSymbolPicker = true
                    } label: {
                        LabeledContent(String(localized: "Idle Symbol")) {
                            Image(systemName: symbolName)
                                .foregroundStyle(idleTint.systemColor)
                        }
                    }
                    Button {
                        activeSymbolPicker = true
                    } label: {
                        LabeledContent(String(localized: "Completed Symbol")) {
                            Image(systemName: activeSymbolName)
                                .foregroundStyle(.green)
                        }
                    }
                    Picker(String(localized: "Idle Tint"), selection: $idleTint) {
                        ForEach(ShortcutTint.allCases) { tint in
                            HStack {
                                Circle().fill(tint.systemColor).frame(width: 12, height: 12)
                                Text(tint.displayName)
                            }
                            .tag(tint)
                        }
                    }
                }

                Section(String(localized: "Dynamic Size")) {
                    Picker(String(localized: "Information Density"), selection: $sizeMode) {
                        ForEach(ShortcutDisplaySize.allCases) { mode in
                            Label(mode.displayName, systemImage: mode.symbolName).tag(mode)
                        }
                    }
                    Text(sizeMode.explanation)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Section(String(localized: "Security")) {
                    Toggle(String(localized: "Confirm Before Running"), isOn: $requiresAuthentication)
                    Text(String(localized: "Asks for confirmation when the control is used from Control Center."))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle(existing == nil ? String(localized: "New Shortcut Profile") : String(localized: "Edit Shortcut Profile"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(String(localized: "Cancel")) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(String(localized: "Done")) { save() }
                        .disabled(!canSave)
                }
            }
            .onAppear(perform: loadExisting)
            .sheet(isPresented: $idleSymbolPicker) {
                SFSymbolPickerView(selectedSymbol: $symbolName)
            }
            .sheet(isPresented: $activeSymbolPicker) {
                SFSymbolPickerView(selectedSymbol: $activeSymbolName)
            }
        }
    }

    private func loadExisting() {
        guard let existing else { return }
        name = existing.name
        shortcutName = existing.shortcutName
        token = existing.token
        symbolName = existing.symbolName
        activeSymbolName = existing.activeSymbolName
        idleTint = existing.idleTint
        requiresAuthentication = existing.requiresAuthentication
        sizeMode = existing.sizeMode
    }

    private func save() {
        guard canSave else { return }
        var profile = existing.flatMap { ShortcutStateStore.shared.profile(id: $0.id) } ?? previewProfile
        profile.name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        profile.shortcutName = shortcutName.trimmingCharacters(in: .whitespacesAndNewlines)
        profile.token = token
        profile.symbolName = symbolName
        profile.activeSymbolName = activeSymbolName
        profile.idleTint = idleTint
        profile.requiresAuthentication = requiresAuthentication
        profile.sizeMode = sizeMode
        profile.updatedAt = .now
        onSave(profile)
        dismiss()
    }
}
