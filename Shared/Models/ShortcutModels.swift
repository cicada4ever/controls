import Foundation

/// Live execution state of a Shortcuts bridge profile.
/// Updated by Controls' own App Intents from a person's Shortcuts automation
/// and rendered directly by the Control Center value providers.
enum ShortcutRunState: String, Codable, CaseIterable, Identifiable, Hashable, Sendable {
    case idle
    case running
    case success
    case failure
    case custom

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .idle: String(localized: "Ready")
        case .running: String(localized: "Running")
        case .success: String(localized: "Completed")
        case .failure: String(localized: "Needs Attention")
        case .custom: String(localized: "Custom State")
        }
    }

    /// Official SF Symbols representing each state.
    var symbolName: String {
        switch self {
        case .idle: "circle"
        case .running: "arrow.triangle.2.circlepath"
        case .success: "checkmark.circle.fill"
        case .failure: "exclamationmark.triangle.fill"
        case .custom: "sparkles"
        }
    }
}

/// System tint options for Shortcuts controls. Only Apple system colors are used.
enum ShortcutTint: String, Codable, CaseIterable, Identifiable, Hashable, Sendable {
    case accent
    case blue
    case green
    case orange
    case purple
    case red
    case teal
    case indigo

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .accent: String(localized: "Accent")
        case .blue: String(localized: "Blue")
        case .green: String(localized: "Green")
        case .orange: String(localized: "Orange")
        case .purple: String(localized: "Purple")
        case .red: String(localized: "Red")
        case .teal: String(localized: "Teal")
        case .indigo: String(localized: "Indigo")
        }
    }
}

/// Controls how much dynamic information a Shortcuts control surfaces.
/// Control Center renders each control at small, medium, or large tile size;
/// this mode selects the symbol and value text that stay legible across them.
enum ShortcutDisplaySize: String, Codable, CaseIterable, Identifiable, Hashable, Sendable {
    case automatic
    case compact
    case regular
    case detailed

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .automatic: String(localized: "Automatic")
        case .compact: String(localized: "Compact")
        case .regular: String(localized: "Regular")
        case .detailed: String(localized: "Detailed")
        }
    }

    var symbolName: String {
        switch self {
        case .automatic: "square.stack.3d.up.fill"
        case .compact: "widget.small"
        case .regular: "widget.medium"
        case .detailed: "widget.large"
        }
    }

    var explanation: String {
        switch self {
        case .automatic: String(localized: "Adapts the symbol and value text to the live state.")
        case .compact: String(localized: "Symbol and a very short state label for small tiles.")
        case .regular: String(localized: "Balanced title, symbol, and state text.")
        case .detailed: String(localized: "Longer status line for larger tiles and widgets.")
        }
    }
}

/// A user-configured bridge between a Control Center control and an Apple Shortcut.
struct ShortcutProfile: Codable, Identifiable, Hashable, Sendable {
    var id: UUID
    var name: String
    /// Name of the person's shortcut in the Shortcuts app, used for guidance only.
    /// Apple does not expose a library enumeration or direct invocation API to apps.
    var shortcutName: String
    /// Stable token included in the trigger notification body so a Shortcuts
    /// notification automation can match the correct profile.
    var token: String
    var symbolName: String
    var activeSymbolName: String
    var idleTint: ShortcutTint
    var state: ShortcutRunState
    var stateTitle: String
    var stateDetail: String
    var runCount: Int
    var lastRunAt: Date?
    var requiresAuthentication: Bool
    var sizeMode: ShortcutDisplaySize
    var createdAt: Date
    var updatedAt: Date

    init(
        id: UUID = UUID(),
        name: String,
        shortcutName: String = "",
        token: String = ShortcutProfile.makeToken(),
        symbolName: String = "command",
        activeSymbolName: String = "checkmark.circle.fill",
        idleTint: ShortcutTint = .accent,
        state: ShortcutRunState = .idle,
        stateTitle: String = "",
        stateDetail: String = "",
        runCount: Int = 0,
        lastRunAt: Date? = nil,
        requiresAuthentication: Bool = false,
        sizeMode: ShortcutDisplaySize = .automatic,
        createdAt: Date = .now,
        updatedAt: Date = .now
    ) {
        self.id = id
        self.name = name
        self.shortcutName = shortcutName
        self.token = token
        self.symbolName = symbolName
        self.activeSymbolName = activeSymbolName
        self.idleTint = idleTint
        self.state = state
        self.stateTitle = stateTitle
        self.stateDetail = stateDetail
        self.runCount = runCount
        self.lastRunAt = lastRunAt
        self.requiresAuthentication = requiresAuthentication
        self.sizeMode = sizeMode
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    static func makeToken() -> String {
        let hex = UUID().uuidString.replacingOccurrences(of: "-", with: "").prefix(8)
        return "\(AppConstants.shortcutTokenPrefix)-\(hex)"
    }

    var activeSymbol: String {
        switch state {
        case .idle: symbolName
        case .running: "arrow.triangle.2.circlepath"
        case .success: activeSymbolName
        case .failure: "exclamationmark.triangle.fill"
        case .custom: symbolName
        }
    }

    var activeTint: ShortcutTint {
        switch state {
        case .idle: idleTint
        case .running: .blue
        case .success: .green
        case .failure: .orange
        case .custom: idleTint
        }
    }

    /// Short value text suitable for the small Control Center tile and Lock Screen.
    var compactValueText: String {
        switch sizeMode {
        case .compact, .automatic:
            switch state {
            case .idle: String(localized: "Ready")
            case .running: String(localized: "Running")
            case .success: String(localized: "Done")
            case .failure: String(localized: "Error")
            case .custom: stateTitle.isEmpty ? String(localized: "Custom") : stateTitle
            }
        case .regular, .detailed:
            stateTitle.isEmpty ? state.displayName : stateTitle
        }
    }

    /// Full value text used on medium and large Control Center tiles and widgets.
    var expandedValueText: String {
        if !stateDetail.isEmpty { return stateDetail }
        if !stateTitle.isEmpty { return stateTitle }
        switch sizeMode {
        case .detailed:
            switch state {
            case .idle:
                return shortcutName.isEmpty ? String(localized: "Tap to run") : "\(String(localized: "Run")) \(shortcutName)"
            case .running:
                return String(localized: "Shortcut in progress")
            case .success:
                return String(localized: "Shortcut completed")
            case .failure:
                return String(localized: "Check Shortcuts automation")
            case .custom:
                return state.displayName
            }
        default:
            return compactValueText
        }
    }

    var momentaryStatus: String {
        if !stateDetail.isEmpty { return stateDetail }
        if !stateTitle.isEmpty { return "\(name): \(stateTitle)" }
        return "\(name): \(state.displayName)"
    }

    var isActiveToggleState: Bool {
        state == .running || state == .success || state == .custom
    }

    var normalizedName: String {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? String(localized: "Untitled Shortcut") : trimmed
    }
}

/// A timestamped transition in a Shortcuts profile, shown in the app's history.
struct ShortcutStateEvent: Codable, Identifiable, Hashable, Sendable {
    let id: UUID
    let profileID: UUID
    let profileName: String
    let state: ShortcutRunState
    let message: String
    let date: Date

    init(
        id: UUID = UUID(),
        profileID: UUID,
        profileName: String,
        state: ShortcutRunState,
        message: String,
        date: Date = .now
    ) {
        self.id = id
        self.profileID = profileID
        self.profileName = profileName
        self.state = state
        self.message = message
        self.date = date
    }
}

/// Codable container persisted in the shared App Group UserDefaults suite.
struct ShortcutBridgeSnapshot: Codable, Sendable {
    var schemaVersion: Int = 1
    var profiles: [ShortcutProfile] = []
    var events: [ShortcutStateEvent] = []
}
