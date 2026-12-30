import AppIntents
import Foundation
import WidgetKit

extension ShortcutRunState: AppEnum {
    static let typeDisplayRepresentation = TypeDisplayRepresentation(name: "Shortcut Control State")

    static let caseDisplayRepresentations: [ShortcutRunState: DisplayRepresentation] = [
        .idle: DisplayRepresentation(title: "Ready", image: .init(systemName: "circle")),
        .running: DisplayRepresentation(title: "Running", image: .init(systemName: "arrow.triangle.2.circlepath")),
        .success: DisplayRepresentation(title: "Completed", image: .init(systemName: "checkmark.circle.fill")),
        .failure: DisplayRepresentation(title: "Needs Attention", image: .init(systemName: "exclamationmark.triangle.fill")),
        .custom: DisplayRepresentation(title: "Custom State", image: .init(systemName: "sparkles"))
    ]
}

enum ShortcutTriggerMode: String, AppEnum {
    case start
    case stop

    static let typeDisplayRepresentation = TypeDisplayRepresentation(name: "Trigger Mode")

    static let caseDisplayRepresentations: [ShortcutTriggerMode: DisplayRepresentation] = [
        .start: DisplayRepresentation(title: "Start"),
        .stop: DisplayRepresentation(title: "Stop")
    ]
}

/// Selectable shortcut profile for Control Center configuration and Shortcuts actions.
struct ShortcutProfileEntity: AppEntity, Identifiable, Hashable, Sendable {
    static let typeDisplayRepresentation = TypeDisplayRepresentation(name: "Shortcut Profile")
    static let defaultQuery = ShortcutProfileQuery()

    let id: String
    let name: String
    let token: String
    let symbolName: String

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(
            title: "\(name)",
            subtitle: "\(token)",
            image: .init(systemName: symbolName)
        )
    }

    var uuid: UUID? { UUID(uuidString: id) }
}

struct ShortcutProfileQuery: EntityQuery {
    func entities(for identifiers: [String]) async throws -> [ShortcutProfileEntity] {
        let set = Set(identifiers)
        return ShortcutStateStore.shared.profiles()
            .filter { set.contains($0.id.uuidString) }
            .map(ShortcutProfileEntity.init(from:))
    }

    func suggestedEntities() async throws -> [ShortcutProfileEntity] {
        ShortcutStateStore.shared.profiles().map(ShortcutProfileEntity.init(from:))
    }

    func defaultResult() async -> ShortcutProfileEntity? {
        ShortcutStateStore.shared.profiles().first.map(ShortcutProfileEntity.init(from:))
    }
}

extension ShortcutProfileEntity {
    init(from profile: ShortcutProfile) {
        self.id = profile.id.uuidString
        self.name = profile.normalizedName
        self.token = profile.token
        self.symbolName = profile.activeSymbol
    }
}

// MARK: - Control Center configuration

struct SelectShortcutControlIntent: ControlConfigurationIntent {
    static let title: LocalizedStringResource = "Select Shortcut Profile"
    static let description = IntentDescription("Choose a shortcut profile to attach to this Control Center control.")

    @Parameter(title: "Shortcut Profile")
    var profile: ShortcutProfileEntity?
}

// MARK: - Home Screen widget configuration (iOS 27 direct Shortcut execution)

struct ShortcutLauncherWidgetIntent: WidgetConfigurationIntent {
    static let title: LocalizedStringResource = "Shortcut Launcher"
    static let description = IntentDescription("Choose an Apple Shortcut or a dynamic Controls profile.")

    /// Opaque system-provided reference. Apple creates this value in the widget
    /// configuration UI; the app never reads a shortcut's actions or parameters.
    @Parameter(title: "Apple Shortcut")
    var shortcut: SystemShortcut?

    @Parameter(title: "Controls Profile")
    var profile: ShortcutProfileEntity?
}

// MARK: - Control Center actions

/// Runs a shortcut profile from a Control Center button without opening any app.
struct RunShortcutButtonIntent: AppIntent {
    static let title: LocalizedStringResource = "Run Shortcut Control"
    static let description = IntentDescription("Triggers the selected Controls shortcut profile from Control Center.")
    static let openAppWhenRun = false

    @Parameter(title: "Shortcut Profile")
    var profile: ShortcutProfileEntity

    init() {
        self.profile = ShortcutProfileEntity(id: "", name: "", token: "", symbolName: "command")
    }

    init(profile: ShortcutProfileEntity) {
        self.profile = profile
    }

    func perform() async throws -> some IntentResult {
        guard let uuid = profile.uuid,
              let stored = ShortcutStateStore.shared.profile(id: uuid) else {
            return .result()
        }
        if stored.requiresAuthentication {
            try await requestConfirmation()
        }
        _ = await ShortcutBridge.trigger(profileID: uuid, action: .start)
        return .result()
    }
}

/// Two-state Control Center toggle backed by a shortcut profile's live state.
struct SetShortcutToggleIntent: SetValueIntent {
    static let title: LocalizedStringResource = "Toggle Shortcut Control"
    static let description = IntentDescription("Starts or stops the selected Controls shortcut profile.")
    static let openAppWhenRun = false

    @Parameter(title: "State")
    var value: Bool

    @Parameter(title: "Shortcut Profile")
    var profile: ShortcutProfileEntity

    init() {
        self.value = false
        self.profile = ShortcutProfileEntity(id: "", name: "", token: "", symbolName: "command")
    }

    init(profile: ShortcutProfileEntity) {
        self.value = false
        self.profile = profile
    }

    func perform() async throws -> some IntentResult {
        guard let uuid = profile.uuid,
              let stored = ShortcutStateStore.shared.profile(id: uuid) else {
            return .result()
        }
        if stored.requiresAuthentication {
            try await requestConfirmation()
        }
        _ = await ShortcutBridge.trigger(profileID: uuid, action: value ? .start : .stop)
        return .result()
    }
}

/// General-purpose trigger usable from Shortcuts, Siri, and Control Center.
struct TriggerShortcutProfileIntent: AppIntent {
    static let title: LocalizedStringResource = "Trigger Shortcut Profile"
    static let description = IntentDescription("Starts or stops a Controls shortcut profile without opening the app.")
    static let openAppWhenRun = false

    @Parameter(title: "Shortcut Profile")
    var profile: ShortcutProfileEntity

    @Parameter(title: "Mode")
    var mode: ShortcutTriggerMode?

    init() {
        self.profile = ShortcutProfileEntity(id: "", name: "", token: "", symbolName: "command")
        self.mode = nil
    }

    init(profile: ShortcutProfileEntity, mode: ShortcutTriggerMode? = nil) {
        self.profile = profile
        self.mode = mode
    }

    func perform() async throws -> some IntentResult {
        guard let uuid = profile.uuid,
              let stored = ShortcutStateStore.shared.profile(id: uuid) else {
            return .result()
        }
        if stored.requiresAuthentication {
            try await requestConfirmation()
        }
        let action: ShortcutTriggerAction = (mode ?? .start) == .stop ? .stop : .start
        _ = await ShortcutBridge.trigger(profileID: uuid, action: action)
        return .result()
    }
}

// MARK: - Shortcuts automation callbacks

/// Called at the end of a person's Shortcuts automation to update Control Center.
struct SetShortcutStateIntent: AppIntent {
    static let title: LocalizedStringResource = "Set Shortcut Control State"
    static let description = IntentDescription("Updates the live state, title, and status text of a Controls shortcut control.")
    static let openAppWhenRun = false

    @Parameter(title: "Shortcut Profile")
    var profile: ShortcutProfileEntity

    @Parameter(title: "State")
    var state: ShortcutRunState

    @Parameter(title: "Title")
    var stateTitle: String?

    @Parameter(title: "Detail")
    var stateDetail: String?

    @Parameter(title: "Event Message")
    var eventMessage: String?

    init() {
        self.profile = ShortcutProfileEntity(id: "", name: "", token: "", symbolName: "command")
        self.state = .idle
        self.stateTitle = nil
        self.stateDetail = nil
        self.eventMessage = nil
    }

    func perform() async throws -> some IntentResult {
        guard let uuid = profile.uuid else { return .result() }
        _ = ShortcutStateStore.shared.setState(
            profileID: uuid,
            state: state,
            title: stateTitle,
            detail: stateDetail,
            message: eventMessage
        )
        ShortcutBridge.reloadShortcutControls()
        return .result()
    }
}

/// Reads the current state of a shortcut profile inside a Shortcuts automation.
struct GetShortcutStateIntent: AppIntent {
    static let title: LocalizedStringResource = "Get Shortcut Control State"
    static let description = IntentDescription("Returns the current state of a Controls shortcut profile.")
    static let openAppWhenRun = false

    @Parameter(title: "Shortcut Profile")
    var profile: ShortcutProfileEntity

    init() {
        self.profile = ShortcutProfileEntity(id: "", name: "", token: "", symbolName: "command")
    }

    func perform() async throws -> some IntentResult & ReturnsValue<String> {
        let state = profile.uuid.flatMap { ShortcutStateStore.shared.profile(id: $0)?.state } ?? .idle
        return .result(value: state.rawValue)
    }
}

/// Resets a shortcut profile back to Ready.
struct ResetShortcutStateIntent: AppIntent {
    static let title: LocalizedStringResource = "Reset Shortcut Control State"
    static let description = IntentDescription("Returns a Controls shortcut control to its ready state.")
    static let openAppWhenRun = false

    @Parameter(title: "Shortcut Profile")
    var profile: ShortcutProfileEntity

    init() {
        self.profile = ShortcutProfileEntity(id: "", name: "", token: "", symbolName: "command")
    }

    func perform() async throws -> some IntentResult {
        guard let uuid = profile.uuid else { return .result() }
        _ = ShortcutStateStore.shared.reset(profileID: uuid)
        ShortcutBridge.reloadShortcutControls()
        return .result()
    }
}
