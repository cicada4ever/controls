import Foundation
import Observation
import SwiftUI
@preconcurrency import UserNotifications

/// Observable view model for the Shortcuts bridge screen.
/// Reads live state from the App Group store shared with the controls extension.
@Observable
@MainActor
final class ShortcutBridgeViewModel {
    private(set) var snapshot = ShortcutBridgeSnapshot()
    private(set) var notificationStatus: UNAuthorizationStatus = .notDetermined
    var searchText = ""
    var errorMessage: String?

    private var pollTask: Task<Void, Never>?

    var profiles: [ShortcutProfile] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        let all = snapshot.profiles.sorted { $0.updatedAt > $1.updatedAt }
        guard !query.isEmpty else { return all }
        return all.filter {
            $0.name.localizedCaseInsensitiveContains(query)
                || $0.shortcutName.localizedCaseInsensitiveContains(query)
                || $0.token.localizedCaseInsensitiveContains(query)
                || $0.state.displayName.localizedCaseInsensitiveContains(query)
        }
    }

    func startMonitoring() async {
        await refreshNotificationStatus()
        refresh()
        pollTask?.cancel()
        pollTask = Task { @MainActor in
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(1.5))
                refresh()
            }
        }
    }

    func stopMonitoring() {
        pollTask?.cancel()
        pollTask = nil
    }

    func refresh() {
        _ = ShortcutStateStore.shared.resolveTimedOutRunningProfiles()
        let updated = ShortcutStateStore.shared.loadSnapshot()
        if updated.profiles != snapshot.profiles || updated.events != snapshot.events {
            snapshot = updated
        }
    }

    func refreshNotificationStatus() async {
        let settings = await UNUserNotificationCenter.current().notificationSettings()
        notificationStatus = settings.authorizationStatus
    }

    func requestNotificationPermission() async {
        do {
            _ = try await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])
        } catch {
            errorMessage = error.localizedDescription
        }
        await refreshNotificationStatus()
    }

    var notificationsEnabled: Bool {
        switch notificationStatus {
        case .authorized, .provisional, .ephemeral: true
        default: false
        }
    }

    func save(_ profile: ShortcutProfile) {
        guard ShortcutStateStore.shared.upsert(profile) else {
            errorMessage = String(localized: "Could not save the shortcut profile.")
            return
        }
        ShortcutBridge.reloadControls()
        refresh()
    }

    func createProfile(
        name: String,
        shortcutName: String,
        symbolName: String,
        activeSymbolName: String,
        tint: ShortcutTint,
        requiresAuthentication: Bool,
        sizeMode: ShortcutDisplaySize
    ) {
        let profile = ShortcutProfile(
            name: name,
            shortcutName: shortcutName,
            token: ShortcutStateStore.shared.makeUniqueToken(),
            symbolName: symbolName,
            activeSymbolName: activeSymbolName,
            idleTint: tint,
            requiresAuthentication: requiresAuthentication,
            sizeMode: sizeMode
        )
        save(profile)
    }

    func duplicate(_ source: ShortcutProfile) {
        var copy = source
        copy.id = UUID()
        copy.name = "\(source.name) \(String(localized: "Copy"))"
        copy.token = ShortcutStateStore.shared.makeUniqueToken()
        copy.state = .idle
        copy.stateTitle = ""
        copy.stateDetail = ""
        copy.runCount = 0
        copy.lastRunAt = nil
        copy.createdAt = .now
        copy.updatedAt = .now
        save(copy)
    }

    func delete(_ profile: ShortcutProfile) {
        guard ShortcutStateStore.shared.delete(id: profile.id) else {
            errorMessage = String(localized: "Could not delete the shortcut profile.")
            return
        }
        ShortcutBridge.reloadControls()
        refresh()
    }

    func resetState(_ profile: ShortcutProfile) {
        _ = ShortcutStateStore.shared.reset(profileID: profile.id)
        ShortcutBridge.reloadShortcutControls()
        refresh()
    }

    func run(_ profile: ShortcutProfile) async {
        _ = await ShortcutBridge.trigger(profileID: profile.id, action: .start)
        await refreshNotificationStatus()
        refresh()
    }

    func stop(_ profile: ShortcutProfile) async {
        _ = await ShortcutBridge.trigger(profileID: profile.id, action: .stop)
        refresh()
    }
}
