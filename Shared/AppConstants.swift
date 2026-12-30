import Foundation

enum AppConstants {
    static let appGroupIdentifier = "group.com.cicada.Controls.T3DV5MD4YZ.shared"
    static let buttonControlKind = "com.cicada.Controls.T3DV5MD4YZ.control.button"
    static let toggleControlKind = "com.cicada.Controls.T3DV5MD4YZ.control.toggle"
    static let shortcutButtonControlKind = "com.cicada.Controls.T3DV5MD4YZ.control.shortcut.button"
    static let shortcutToggleControlKind = "com.cicada.Controls.T3DV5MD4YZ.control.shortcut.toggle"
    static let shortcutLauncherWidgetKind = "com.cicada.Controls.T3DV5MD4YZ.widget.shortcut.launcher"
    static let storeFilename = "ControlCenterBuilder.store"

    /// Key for the App Group UserDefaults suite holding the Shortcuts bridge state.
    static let shortcutBridgeStorageKey = "shortcutBridge.v1"

    /// Category identifier attached to trigger notifications so the system and
    /// Shortcuts automations can identify a Controls bridge event.
    static let shortcutTriggerCategory = "com.cicada.Controls.T3DV5MD4YZ.shortcut.trigger"

    /// Prefix used in the notification body so a person's Shortcuts automation
    /// can reliably filter for Controls trigger notifications.
    static let shortcutTokenPrefix = "CONTROLS-RUN"

    static var sharedContainerURL: URL? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroupIdentifier)
    }

    static var sharedFilesDirectory: URL? {
        guard let base = sharedContainerURL else { return nil }
        let dir = base.appendingPathComponent("ActionFiles", isDirectory: true)
        if !FileManager.default.fileExists(atPath: dir.path) {
            try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        }
        return dir
    }

    /// Official SF Symbols only. No third-party or custom artwork is used anywhere in the app.
    static let curatedSymbols: [String] = [
        "bolt.fill", "bolt.slash.fill", "play.fill", "pause.fill", "playpause.fill",
        "timer", "stopwatch.fill", "alarm.fill", "doc.on.clipboard", "doc.on.clipboard.fill",
        "doc.badge.plus", "folder.fill", "network", "waveform", "sparkles",
        "function", "plus.forwardslash.minus", "dice.fill", "bell.fill", "bell.badge.fill",
        "bookmark.fill", "paperplane.fill", "checkmark.circle.fill", "xmark.circle.fill",
        "switch.2", "lightbulb.fill", "lightbulb.slash.fill", "moon.fill", "sun.max.fill",
        "lock.fill", "lock.open.fill", "mic.fill", "speaker.wave.2.fill", "camera.fill",
        "qrcode", "link", "tag.fill", "flag.fill", "star.fill", "heart.fill",
        "flame.fill", "drop.fill", "leaf.fill", "hammer.fill", "wrench.and.screwdriver.fill",
        "gearshape.fill", "arrow.clockwise", "square.and.arrow.up", "tray.and.arrow.down.fill",
        "list.bullet", "checklist", "calendar", "clock.fill", "location.fill", "house.fill",
        "command", "square.3.layers.3d", "app.connected.to.app.below.fill",
        "arrow.triangle.2.circlepath", "checkmark.seal.fill", "exclamationmark.triangle.fill",
        "ellipsis.circle.fill", "circle.dashed", "square.stack.3d.up.fill",
        "widget.small", "widget.medium", "widget.large", "rectangle.3.group.fill"
    ]
}
