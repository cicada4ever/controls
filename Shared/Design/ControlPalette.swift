import SwiftUI

/// Maps saved controls and shortcuts to Apple system colors only.
extension ControlTintOption {
    var systemColor: Color {
        switch self {
        case .accent: .accentColor
        case .blue: .blue
        case .green: .green
        case .orange: .orange
        case .indigo: .indigo
        case .red: .red
        case .purple: .purple
        case .pink: .pink
        case .teal: .teal
        case .yellow: .yellow
        case .gray: .gray
        }
    }
}

extension ShortcutTint {
    var systemColor: Color {
        switch self {
        case .accent: .accentColor
        case .blue: .blue
        case .green: .green
        case .orange: .orange
        case .purple: .purple
        case .red: .red
        case .teal: .teal
        case .indigo: .indigo
        }
    }
}

/// Reusable configurations of Apple's real Liquid Glass material (iOS 26/27).
enum LiquidGlassMaterial {
    /// Interactive glass for custom buttons and tappable control tiles.
    static let interactive = Glass.regular.interactive()
    /// Non-interactive glass for informational badges and pinned status chips.
    static let regular = Glass.regular
}
