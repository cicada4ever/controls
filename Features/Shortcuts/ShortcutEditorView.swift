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
    @State private var activeSymbolPicker = false
    @State private var idleSymbolPicker = false
    private var canSave: Bool {
        !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        NavigationStack {
            Form {

                Section(String(localized: "Identity")) {
                    TextField(String(localized: "Control Name"), text: $name)
                    TextField(String(localized: "Shortcut Name (for reference)"), text: $shortcutName)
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
    }

    private func save() {
        guard canSave else { return }
        var profile: ShortcutProfile
        if let storedProfile = existing.flatMap({ ShortcutStateStore.shared.profile(id: $0.id) }) {
            profile = storedProfile
        } else if let existing {
            profile = existing
        } else {
            profile = ShortcutProfile(name: name)
        }
        profile.name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        profile.shortcutName = shortcutName.trimmingCharacters(in: .whitespacesAndNewlines)
        profile.token = token
        profile.symbolName = symbolName
        profile.activeSymbolName = activeSymbolName
        profile.idleTint = idleTint
        profile.requiresAuthentication = requiresAuthentication
        profile.sizeMode = existing?.sizeMode ?? .automatic
        profile.updatedAt = .now
        onSave(profile)
        dismiss()
    }
}
