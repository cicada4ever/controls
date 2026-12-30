import Foundation
import WidgetKit
@preconcurrency import UserNotifications

/// Which direction a Control Center interaction represents.
enum ShortcutTriggerAction: String, Sendable {
    case start
    case stop
}

/// Result of asking the system to deliver a Shortcuts automation trigger.
enum ShortcutTriggerOutcome: Equatable, Sendable {
    case triggered
    case unknownProfile
    case notificationsDisabled
    case deliveryFailed(String)

    var isSuccess: Bool { self == .triggered }

    var failureDetail: String {
        switch self {
        case .triggered: ""
        case .unknownProfile: String(localized: "Shortcut profile no longer exists")
        case .notificationsDisabled: String(localized: "Allow notifications in Settings to run shortcuts from Control Center")
        case .deliveryFailed(let error): error
        }
    }
}

/// Bridges a Control Center interaction to a person's own Shortcuts automation
/// using only official Apple APIs: an App Intent posts a local notification with a
/// stable token; a "When I receive a notification from Controls" automation runs
/// the chosen shortcut; the shortcut calls back through Controls' App Intents to
/// update the control's live state. No app is opened at any point.
enum ShortcutBridge {
    static func reloadControls() {
        ControlCenter.shared.reloadAllControls()
    }

    static func reloadShortcutControls() {
        ControlCenter.shared.reloadControls(ofKind: AppConstants.shortcutButtonControlKind)
        ControlCenter.shared.reloadControls(ofKind: AppConstants.shortcutToggleControlKind)
    }

    /// Updates shared state, delivers the notification trigger, and refreshes the controls.
    @discardableResult
    static func trigger(profileID: UUID, action: ShortcutTriggerAction) async -> ShortcutTriggerOutcome {
        let store = ShortcutStateStore.shared

        switch action {
        case .start:
            guard let running = store.beginRun(profileID: profileID) else {
                return .unknownProfile
            }
            let outcome = await postTrigger(for: running, action: "start")
            if !outcome.isSuccess {
                _ = store.setState(
                    profileID: profileID,
                    state: .failure,
                    title: String(localized: "Trigger failed"),
                    detail: outcome.failureDetail,
                    message: outcome.failureDetail
                )
            }
            reloadShortcutControls()
            return outcome

        case .stop:
            guard let profile = store.profile(id: profileID) else {
                return .unknownProfile
            }
            _ = store.reset(profileID: profileID)
            let outcome = await postTrigger(for: profile, action: "stop")
            reloadShortcutControls()
            return outcome
        }
    }

    /// Delivers a notification that a Shortcuts notification automation can match.
    static func postTrigger(for profile: ShortcutProfile, action: String) async -> ShortcutTriggerOutcome {
        let center = UNUserNotificationCenter.current()
        let settings = await center.notificationSettings()
        let authorized: Bool
        switch settings.authorizationStatus {
        case .authorized, .provisional, .ephemeral:
            authorized = true
        default:
            authorized = false
        }
        guard authorized else { return .notificationsDisabled }

        let content = UNMutableNotificationContent()
        let actionWord = action == "stop" ? String(localized: "Stop") : String(localized: "Run")
        let shortcutLabel = profile.shortcutName.isEmpty ? profile.normalizedName : profile.shortcutName
        content.title = "\(String(localized: "Controls")) · \(profile.normalizedName)"
        content.body = "\(profile.token) · \(actionWord) \(shortcutLabel)"
        content.sound = .default
        content.interruptionLevel = .active
        content.categoryIdentifier = AppConstants.shortcutTriggerCategory
        content.threadIdentifier = AppConstants.appGroupIdentifier
        content.userInfo = [
            "token": profile.token,
            "profileID": profile.id.uuidString,
            "action": action
        ]

        let request = UNNotificationRequest(
            identifier: "\(AppConstants.shortcutTriggerCategory).\(profile.id.uuidString).\(UUID().uuidString)",
            content: content,
            trigger: nil
        )
        do {
            try await center.add(request)
            return .triggered
        } catch {
            return .deliveryFailed(error.localizedDescription)
        }
    }

    /// Text to filter on in a Shortcuts "When I receive a notification" automation.
    static func automationFilterText(for profile: ShortcutProfile) -> String {
        profile.token
    }
}
