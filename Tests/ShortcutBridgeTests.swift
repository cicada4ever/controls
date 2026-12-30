import XCTest
@testable import ControlCenterBuilder

final class ShortcutBridgeTests: XCTestCase {
    func testProfileTokenUsesBridgePrefix() {
        let token = ShortcutProfile.makeToken()

        XCTAssertTrue(token.hasPrefix("\(AppConstants.shortcutTokenPrefix)-"))
        XCTAssertEqual(token.count, AppConstants.shortcutTokenPrefix.count + 9)
    }

    func testStoreUpsertSetStateAndReset() throws {
        let store = try makeStore()
        let profile = ShortcutProfile(name: "Focus", shortcutName: "Focus Mode")

        XCTAssertTrue(store.upsert(profile))

        let updated = try XCTUnwrap(store.setState(
            profileID: profile.id,
            state: .success,
            title: "Done",
            detail: "Focus enabled",
            message: "Shortcut completed"
        ))
        XCTAssertEqual(updated.state, .success)
        XCTAssertEqual(updated.stateTitle, "Done")
        XCTAssertEqual(updated.stateDetail, "Focus enabled")
        XCTAssertEqual(updated.activeSymbol, profile.activeSymbolName)
        XCTAssertEqual(store.events(limit: 1).first?.message, "Shortcut completed")

        let reset = try XCTUnwrap(store.reset(profileID: profile.id))
        XCTAssertEqual(reset.state, .idle)
        XCTAssertEqual(reset.stateTitle, "")
        XCTAssertEqual(reset.stateDetail, "")
    }

    func testBeginRunMarksRunningAndIncrementsRunCount() throws {
        let store = try makeStore()
        let profile = ShortcutProfile(name: "Launch", shortcutName: "Morning Routine")
        XCTAssertTrue(store.upsert(profile))

        let running = try XCTUnwrap(store.beginRun(profileID: profile.id))

        XCTAssertEqual(running.state, .running)
        XCTAssertEqual(running.runCount, 1)
        XCTAssertNotNil(running.lastRunAt)
        XCTAssertEqual(store.events(limit: 1).first?.state, .running)
    }

    func testTimedOutRunningProfileBecomesFailure() throws {
        let store = try makeStore()
        var profile = ShortcutProfile(
            name: "Stuck",
            state: .running,
            stateTitle: "Running",
            lastRunAt: Date(timeIntervalSinceNow: -10)
        )
        profile.updatedAt = Date(timeIntervalSinceNow: -10)
        XCTAssertTrue(store.upsert(profile))

        XCTAssertTrue(store.resolveTimedOutRunningProfiles(timeout: 1))

        let recovered = try XCTUnwrap(store.profile(id: profile.id))
        XCTAssertEqual(recovered.state, .failure)
        XCTAssertEqual(recovered.stateTitle, "Timed out")
    }

    func testStoreCapsRecentEvents() throws {
        let store = try makeStore()
        let profile = ShortcutProfile(name: "Events")
        XCTAssertTrue(store.upsert(profile))

        for index in 0..<85 {
            _ = store.setState(profileID: profile.id, state: .idle, message: "event \(index)")
        }

        XCTAssertEqual(store.events(limit: 200).count, 80)
    }

    func testStoreGeneratesUniqueTokens() throws {
        let store = try makeStore()
        let first = ShortcutProfile(name: "First", token: store.makeUniqueToken())
        XCTAssertTrue(store.upsert(first))

        let secondToken = store.makeUniqueToken()

        XCTAssertNotEqual(secondToken, first.token)
        XCTAssertNil(store.profile(token: "missing"))
        XCTAssertEqual(store.profile(token: first.token.lowercased())?.id, first.id)
    }


    func testConcurrentUpsertsDoNotLoseProfiles() async throws {
        let store = try makeStore()

        await withTaskGroup(of: Bool.self) { group in
            for index in 0..<32 {
                group.addTask {
                    store.upsert(ShortcutProfile(name: "Concurrent \\(index)"))
                }
            }

            for await saved in group {
                XCTAssertTrue(saved)
            }
        }

        XCTAssertEqual(store.profiles().count, 32)
    }

    private func makeStore() throws -> ShortcutStateStore {
        let suiteName = "com.cicada.Controls.Tests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defaults.removePersistentDomain(forName: suiteName)
        return ShortcutStateStore(defaults: defaults)
    }
}
