import Foundation
import SwiftData

enum ControlTemplateKind: String, Codable, CaseIterable, Identifiable, Sendable {
    case button
    case toggle

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .button: String(localized: "Button")
        case .toggle: String(localized: "Toggle")
        }
    }

    var systemImage: String {
        switch self {
        case .button: "circle.inset.filled"
        case .toggle: "switch.2"
        }
    }
}

enum ControlTintOption: String, Codable, CaseIterable, Identifiable, Sendable {
    case accent
    case blue
    case green
    case orange
    case indigo
    case red

    var id: String { rawValue }

    var displayName: String {
        rawValue.capitalized
    }
}

@Model
final class ControlConfig {
    @Attribute(.unique) var id: UUID
    var name: String
    var templateRawValue: String
    var symbolName: String
    var offSymbolName: String
    var statusLabel: String
    var onLabel: String
    var offLabel: String
    var actionHint: String
    var tintRawValue: String
    var isOn: Bool
    var requiresUnlock: Bool
    var confirmDestructive: Bool
    var lastStatusMessage: String
    var lastRunAt: Date?
    var createdAt: Date
    var updatedAt: Date
    var actionsJSON: Data

    init(
        id: UUID = UUID(),
        name: String,
        template: ControlTemplateKind,
        symbolName: String = "bolt.fill",
        offSymbolName: String = "bolt.slash.fill",
        statusLabel: String = "",
        onLabel: String = "On",
        offLabel: String = "Off",
        actionHint: String = "Run control",
        tint: ControlTintOption = .accent,
        isOn: Bool = false,
        requiresUnlock: Bool = false,
        confirmDestructive: Bool = false,
        actions: [ConfiguredAction] = []
    ) {
        self.id = id
        self.name = name
        self.templateRawValue = template.rawValue
        self.symbolName = symbolName
        self.offSymbolName = offSymbolName
        self.statusLabel = statusLabel
        self.onLabel = onLabel
        self.offLabel = offLabel
        self.actionHint = actionHint
        self.tintRawValue = tint.rawValue
        self.isOn = isOn
        self.requiresUnlock = requiresUnlock
        self.confirmDestructive = confirmDestructive
        self.lastStatusMessage = ""
        self.lastRunAt = nil
        self.createdAt = .now
        self.updatedAt = .now
        self.actionsJSON = (try? JSONEncoder().encode(actions)) ?? Data("[]".utf8)
    }

    var template: ControlTemplateKind {
        get { ControlTemplateKind(rawValue: templateRawValue) ?? .button }
        set { templateRawValue = newValue.rawValue }
    }

    var tint: ControlTintOption {
        get { ControlTintOption(rawValue: tintRawValue) ?? .accent }
        set { tintRawValue = newValue.rawValue }
    }

    var actions: [ConfiguredAction] {
        get { (try? JSONDecoder().decode([ConfiguredAction].self, from: actionsJSON)) ?? [] }
        set { actionsJSON = (try? JSONEncoder().encode(newValue)) ?? Data("[]".utf8) }
    }
}

struct ControlConfigSnapshot: Identifiable, Hashable, Sendable {
    let id: UUID
    let name: String
    let template: ControlTemplateKind
    let symbolName: String
    let offSymbolName: String
    let statusLabel: String
    let onLabel: String
    let offLabel: String
    let actionHint: String
    let tint: ControlTintOption
    let isOn: Bool
    let requiresUnlock: Bool
    let confirmDestructive: Bool
    let actions: [ConfiguredAction]
    let lastStatusMessage: String
    let lastRunAt: Date?

    init(from model: ControlConfig) {
        self.id = model.id
        self.name = model.name
        self.template = model.template
        self.symbolName = model.symbolName
        self.offSymbolName = model.offSymbolName
        self.statusLabel = model.statusLabel
        self.onLabel = model.onLabel
        self.offLabel = model.offLabel
        self.actionHint = model.actionHint
        self.tint = model.tint
        self.isOn = model.isOn
        self.requiresUnlock = model.requiresUnlock
        self.confirmDestructive = model.confirmDestructive
        self.actions = model.actions
        self.lastStatusMessage = model.lastStatusMessage
        self.lastRunAt = model.lastRunAt
    }

    func activeSymbol(for state: Bool) -> String {
        switch template {
        case .button: symbolName
        case .toggle: state ? symbolName : offSymbolName
        }
    }

    func activeValueText(for state: Bool) -> String {
        switch template {
        case .button: statusLabel
        case .toggle: state ? onLabel : offLabel
        }
    }
}
