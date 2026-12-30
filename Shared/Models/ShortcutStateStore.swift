import Foundation
import Darwin

/// Shared, process-safe persistence for the Shortcuts Control Center bridge.
/// Every read-modify-write transaction is serialized across the app and its
/// Control Center extension using a lock file in the shared App Group.
final class ShortcutStateStore: @unchecked Sendable {
    static let shared = ShortcutStateStore()

    private let lock = NSLock()
    private let defaults: UserDefaults?
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    init(defaults: UserDefaults? = UserDefaults(suiteName: AppConstants.appGroupIdentifier)) {
        self.defaults = defaults
        encoder.dateEncodingStrategy = .iso8601
        decoder.dateDecodingStrategy = .iso8601
    }

    func loadSnapshot() -> ShortcutBridgeSnapshot {
        withExclusiveAccess {
            readSnapshotUnlocked()
        }
    }

    @discardableResult
    func saveSnapshot(_ snapshot: ShortcutBridgeSnapshot) -> Bool {
        withExclusiveAccess {
            writeSnapshotUnlocked(snapshot)
        }
    }

    func profiles() -> [ShortcutProfile] {
        loadSnapshot().profiles.sorted { $0.createdAt > $1.createdAt }
    }

    func profile(id: UUID) -> ShortcutProfile? {
        loadSnapshot().profiles.first { $0.id == id }
    }

    func profile(token: String) -> ShortcutProfile? {
        let needle = token.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        guard !needle.isEmpty else { return nil }
        return loadSnapshot().profiles.first { $0.token.uppercased() == needle }
    }

    func upsert(_ profile: ShortcutProfile) -> Bool {
        withExclusiveAccess {
            var snapshot = readSnapshotUnlocked()
            if let index = snapshot.profiles.firstIndex(where: { $0.id == profile.id }) {
                snapshot.profiles[index] = profile
            } else {
                snapshot.profiles.append(profile)
            }
            return writeSnapshotUnlocked(snapshot)
        }
    }

    @discardableResult
    func delete(id: UUID) -> Bool {
        withExclusiveAccess {
            var snapshot = readSnapshotUnlocked()
            snapshot.profiles.removeAll { $0.id == id }
            snapshot.events.removeAll { $0.profileID == id }
            return writeSnapshotUnlocked(snapshot)
        }
    }

    /// Generates a token that does not collide with an existing profile.
    func makeUniqueToken() -> String {
        withExclusiveAccess {
            let existing = Set(readSnapshotUnlocked().profiles.map { $0.token.uppercased() })
            var token = ShortcutProfile.makeToken()
            while existing.contains(token.uppercased()) {
                token = ShortcutProfile.makeToken()
            }
            return token
        }
    }

    /// Marks a profile as running in response to a Control Center tap.
    @discardableResult
    func beginRun(profileID: UUID) -> ShortcutProfile? {
        withExclusiveAccess {
            var snapshot = readSnapshotUnlocked()
            guard let index = snapshot.profiles.firstIndex(where: { $0.id == profileID }) else {
                return nil
            }

            snapshot.profiles[index].state = .running
            snapshot.profiles[index].stateTitle = String(localized: "Running")
            snapshot.profiles[index].stateDetail = ""
            snapshot.profiles[index].runCount += 1
            snapshot.profiles[index].lastRunAt = .now
            snapshot.profiles[index].updatedAt = .now
            let updated = snapshot.profiles[index]

            snapshot.events.insert(
                ShortcutStateEvent(
                    profileID: updated.id,
                    profileName: updated.name,
                    state: .running,
                    message: String(localized: "Trigger sent")
                ),
                at: 0
            )
            trimEvents(&snapshot)
            return writeSnapshotUnlocked(snapshot) ? updated : nil
        }
    }

    /// Applies a state callback from a person's Shortcuts automation.
    @discardableResult
    func setState(
        profileID: UUID,
        state: ShortcutRunState,
        title: String? = nil,
        detail: String? = nil,
        message: String? = nil
    ) -> ShortcutProfile? {
        withExclusiveAccess {
            var snapshot = readSnapshotUnlocked()
            guard let index = snapshot.profiles.firstIndex(where: { $0.id == profileID }) else {
                return nil
            }

            snapshot.profiles[index].state = state
            snapshot.profiles[index].stateTitle = (title ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            snapshot.profiles[index].stateDetail = (detail ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            if state != .running {
                snapshot.profiles[index].lastRunAt = .now
            }
            snapshot.profiles[index].updatedAt = .now
            let updated = snapshot.profiles[index]

            let eventMessage: String
            if let message, !message.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                eventMessage = message
            } else {
                eventMessage = state.displayName
            }
            snapshot.events.insert(
                ShortcutStateEvent(
                    profileID: updated.id,
                    profileName: updated.name,
                    state: state,
                    message: eventMessage
                ),
                at: 0
            )
            trimEvents(&snapshot)
            return writeSnapshotUnlocked(snapshot) ? updated : nil
        }
    }

    /// Resets a profile to its idle presentation without deleting its history.
    @discardableResult
    func reset(profileID: UUID) -> ShortcutProfile? {
        setState(
            profileID: profileID,
            state: .idle,
            title: "",
            detail: "",
            message: String(localized: "State reset")
        )
    }

    func events(limit: Int = 40) -> [ShortcutStateEvent] {
        Array(loadSnapshot().events.prefix(limit))
    }

    /// Recovers controls left in "Running" if a Shortcut never called back.
    @discardableResult
    func resolveTimedOutRunningProfiles(timeout: TimeInterval = 900) -> Bool {
        withExclusiveAccess {
            var snapshot = readSnapshotUnlocked()
            let cutoff = Date().addingTimeInterval(-timeout)
            var changed = false

            for index in snapshot.profiles.indices where snapshot.profiles[index].state == .running {
                let reference = snapshot.profiles[index].lastRunAt ?? snapshot.profiles[index].updatedAt
                guard reference < cutoff else { continue }

                snapshot.profiles[index].state = .failure
                snapshot.profiles[index].stateTitle = String(localized: "Timed out")
                snapshot.profiles[index].stateDetail = String(localized: "No state update from Shortcuts")
                snapshot.profiles[index].updatedAt = .now
                snapshot.events.insert(
                    ShortcutStateEvent(
                        profileID: snapshot.profiles[index].id,
                        profileName: snapshot.profiles[index].name,
                        state: .failure,
                        message: String(localized: "Timed out waiting for Shortcuts")
                    ),
                    at: 0
                )
                changed = true
            }

            guard changed else { return false }
            trimEvents(&snapshot)
            return writeSnapshotUnlocked(snapshot)
        }
    }

    private func withExclusiveAccess<T>(_ operation: () -> T) -> T {
        lock.lock()
        defer { lock.unlock() }

        guard let containerURL = AppConstants.sharedContainerURL else {
            return operation()
        }

        let lockURL = containerURL.appendingPathComponent("ShortcutStateStore.lock")
        let descriptor = Darwin.open(lockURL.path, O_CREAT | O_RDWR, S_IRUSR | S_IWUSR)
        guard descriptor >= 0 else {
            return operation()
        }
        guard Darwin.flock(descriptor, LOCK_EX) == 0 else {
            Darwin.close(descriptor)
            return operation()
        }

        defer {
            _ = Darwin.flock(descriptor, LOCK_UN)
            Darwin.close(descriptor)
        }
        return operation()
    }

    private func readSnapshotUnlocked() -> ShortcutBridgeSnapshot {
        guard let data = defaults?.data(forKey: AppConstants.shortcutBridgeStorageKey) else {
            return ShortcutBridgeSnapshot()
        }
        do {
            return try decoder.decode(ShortcutBridgeSnapshot.self, from: data)
        } catch {
            // Preserve corrupt bytes for recovery; never treat corruption as an empty store.
            return ShortcutBridgeSnapshot()
        }
    }

    private func writeSnapshotUnlocked(_ snapshot: ShortcutBridgeSnapshot) -> Bool {
        guard let data = try? encoder.encode(snapshot), let defaults else { return false }
        if let existing = defaults.data(forKey: AppConstants.shortcutBridgeStorageKey),
           (try? decoder.decode(ShortcutBridgeSnapshot.self, from: existing)) == nil {
            return false
        }
        defaults.set(data, forKey: AppConstants.shortcutBridgeStorageKey)
        return defaults.synchronize()
    }

    private func trimEvents(_ snapshot: inout ShortcutBridgeSnapshot) {
        if snapshot.events.count > 80 {
            snapshot.events = Array(snapshot.events.prefix(80))
        }
    }
}
