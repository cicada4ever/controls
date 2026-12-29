import Foundation

enum AppConstants {
    static let appGroupIdentifier = "group.com.cicada.Controls.T3DV5MD4YZ.shared"
    static let buttonControlKind = "com.cicada.Controls.T3DV5MD4YZ.control.button"
    static let toggleControlKind = "com.cicada.Controls.T3DV5MD4YZ.control.toggle"
    static let storeFilename = "ControlCenterBuilder.store"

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
        "list.bullet", "checklist", "calendar", "clock.fill", "location.fill", "house.fill"
    ]
}
