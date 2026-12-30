import AppIntents

/// Exposes Controls' state callback actions to the Shortcuts app so a person's
/// own automations can report live results back to Control Center.
struct ControlsAppShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: SetShortcutStateIntent(),
            phrases: [
                "Set \(.applicationName) shortcut state",
                "Update \(.applicationName) control state"
            ],
            shortTitle: "Set Shortcut Control State",
            systemImageName: "switch.2"
        )
        AppShortcut(
            intent: GetShortcutStateIntent(),
            phrases: ["Get \(.applicationName) shortcut state"],
            shortTitle: "Get Shortcut Control State",
            systemImageName: "arrow.triangle.2.circlepath"
        )
        AppShortcut(
            intent: ResetShortcutStateIntent(),
            phrases: ["Reset \(.applicationName) shortcut state"],
            shortTitle: "Reset Shortcut Control State",
            systemImageName: "arrow.counterclockwise"
        )
    }
}
