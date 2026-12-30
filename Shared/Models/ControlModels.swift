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
    case purple
    case pink
    case teal
    case yellow
    case gray

    var id: String { rawValue }

    var displayName: String {
        rawValue.capitalized
    }
}

struct ControlCategoryDefinition: Codable, Hashable, Identifiable, Sendable {
    var name: String
    var tint: ControlTintOption

    var id: String { name.localizedLowercase }
}

enum ControlCategoryStore {
    private static let storageKey = "controls.userCategories.v1"

    static func load() -> [ControlCategoryDefinition] {
        let defaults = UserDefaults(suiteName: AppConstants.appGroupIdentifier)
        if let data = defaults?.data(forKey: storageKey) {
            do {
                return normalized(try JSONDecoder().decode([ControlCategoryDefinition].self, from: data))
            } catch {
                // Keep corrupt category data intact for recovery instead of silently overwriting it.
                return defaultCategories
            }
        }

        _ = save(defaultCategories)
        return defaultCategories
    }

    private static var defaultCategories: [ControlCategoryDefinition] {
        [
            ControlCategoryDefinition(name: "Uncategorized", tint: .gray),
            ControlCategoryDefinition(name: "Work", tint: .blue),
            ControlCategoryDefinition(name: "Personal", tint: .purple)
        ]
    }

    @discardableResult
    static func add(name: String, tint: ControlTintOption) -> [ControlCategoryDefinition] {
        let cleaned = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty, cleaned.count <= 32 else { return load() }
        var categories = load()
        guard !categories.contains(where: { $0.name.localizedCaseInsensitiveCompare(cleaned) == .orderedSame }) else {
            return categories
        }
        categories.append(ControlCategoryDefinition(name: cleaned, tint: tint))
        return save(categories) ? categories : load()
    }

    static func tint(for name: String) -> ControlTintOption {
        load().first { $0.name.localizedCaseInsensitiveCompare(name) == .orderedSame }?.tint ?? .gray
    }

    @discardableResult
    private static func save(_ categories: [ControlCategoryDefinition]) -> Bool {
        guard let defaults = UserDefaults(suiteName: AppConstants.appGroupIdentifier),
              let data = try? JSONEncoder().encode(normalized(categories)) else {
            return false
        }
        if let existing = defaults.data(forKey: storageKey),
           (try? JSONDecoder().decode([ControlCategoryDefinition].self, from: existing)) == nil {
            return false
        }
        defaults.set(data, forKey: storageKey)
        return defaults.synchronize()
    }

    private static func normalized(_ categories: [ControlCategoryDefinition]) -> [ControlCategoryDefinition] {
        var seen = Set<String>()
        return categories.filter { category in
            let name = category.name.trimmingCharacters(in: .whitespacesAndNewlines)
            return !name.isEmpty && seen.insert(name.localizedLowercase).inserted
        }
    }
}

@Model
final class ControlConfig {
    @Attribute(.unique) var id: UUID
    var name: String
    var collectionName: String = "Uncategorized"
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
        collectionName: String = "Uncategorized",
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
        self.collectionName = collectionName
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

    var actionsAreReadable: Bool {
        (try? JSONDecoder().decode([ConfiguredAction].self, from: actionsJSON)) != nil
    }

    var actions: [ConfiguredAction] {
        get { (try? JSONDecoder().decode([ConfiguredAction].self, from: actionsJSON)) ?? [] }
        set {
            guard actionsAreReadable, let encoded = try? JSONEncoder().encode(newValue) else {
                return
            }
            actionsJSON = encoded
        }
    }
}

struct ControlConfigSnapshot: Identifiable, Hashable, Sendable {
    let id: UUID
    let name: String
    let collectionName: String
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
        self.collectionName = model.collectionName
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
