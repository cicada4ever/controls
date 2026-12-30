import AppIntents
import Foundation
import WidgetKit

struct RunCustomButtonIntent: AppIntent {
    static let title: LocalizedStringResource = "Run Custom Button Control"
    static let supportedModes: IntentModes = [.background]

    @Parameter(title: "Control ID")
    var controlID: String

    init() {
        self.controlID = ""
    }

    init(controlID: UUID) {
        self.controlID = controlID.uuidString
    }

    func perform() async throws -> some IntentResult {
        guard let uuid = UUID(uuidString: controlID),
              let snapshot = SwiftDataStore.fetchSnapshot(id: uuid) else {
            return .result()
        }

        let shortcutRequiresConfirmation = snapshot.actions.contains { action in
            guard action.kind == .triggerShortcutProfile,
                  let rawID = action.parameters["profileID"],
                  let profileID = UUID(uuidString: rawID),
                  let profile = ShortcutStateStore.shared.profile(id: profileID) else {
                return false
            }
            return profile.requiresAuthentication
        }
        let hasDestructiveAction = snapshot.actions.contains { action in
            if ActionRegistry.definition(for: action.kind).isDestructive {
                return true
            }
            return action.kind == .httpRequest &&
                (action.parameters["method"] ?? "GET").uppercased() == "DELETE"
        }
        let needsConfirmation = snapshot.requiresUnlock || shortcutRequiresConfirmation ||
            (snapshot.confirmDestructive && hasDestructiveAction)
        if needsConfirmation {
            try await requestConfirmation()
        }

        let result = await ActionExecutor.shared.executeSequence(snapshot.actions, targetState: nil)
        SwiftDataStore.updateControlState(id: uuid, isOn: nil, statusMessage: result.summary)
        ControlCenter.shared.reloadControls(ofKind: AppConstants.buttonControlKind)
        return .result()
    }
}

struct SetCustomToggleIntent: SetValueIntent {
    static let title: LocalizedStringResource = "Toggle Custom Control"
    static let supportedModes: IntentModes = [.background]

    @Parameter(title: "State")
    var value: Bool

    @Parameter(title: "Control ID")
    var controlID: String

    init() {
        self.value = false
        self.controlID = ""
    }

    init(controlID: UUID) {
        self.value = false
        self.controlID = controlID.uuidString
    }

    func perform() async throws -> some IntentResult {
        guard let uuid = UUID(uuidString: controlID),
              let snapshot = SwiftDataStore.fetchSnapshot(id: uuid) else {
            return .result()
        }

        let shortcutRequiresConfirmation = snapshot.actions.contains { action in
            guard action.kind == .triggerShortcutProfile,
                  let rawID = action.parameters["profileID"],
                  let profileID = UUID(uuidString: rawID),
                  let profile = ShortcutStateStore.shared.profile(id: profileID) else {
                return false
            }
            return profile.requiresAuthentication
        }
        let hasDestructiveAction = snapshot.actions.contains { action in
            if ActionRegistry.definition(for: action.kind).isDestructive {
                return true
            }
            return action.kind == .httpRequest &&
                (action.parameters["method"] ?? "GET").uppercased() == "DELETE"
        }
        let needsConfirmation = snapshot.requiresUnlock || shortcutRequiresConfirmation ||
            (snapshot.confirmDestructive && hasDestructiveAction)
        if needsConfirmation {
            try await requestConfirmation()
        }

        let result = await ActionExecutor.shared.executeSequence(snapshot.actions, targetState: value)
        SwiftDataStore.updateControlState(
            id: uuid,
            isOn: result.succeeded ? value : nil,
            statusMessage: result.summary
        )
        ControlCenter.shared.reloadControls(ofKind: AppConstants.toggleControlKind)
        return .result()
    }
}
