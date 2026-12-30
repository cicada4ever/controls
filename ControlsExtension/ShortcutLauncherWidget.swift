import AppIntents
import SwiftUI
import WidgetKit

struct ShortcutLauncherEntry: TimelineEntry {
    let date: Date
    let configuration: ShortcutLauncherWidgetIntent
    let profile: ShortcutProfile?
    let recentEvent: ShortcutStateEvent?
}

struct ShortcutLauncherProvider: AppIntentTimelineProvider {
    typealias Entry = ShortcutLauncherEntry
    typealias Intent = ShortcutLauncherWidgetIntent

    func placeholder(in context: Context) -> ShortcutLauncherEntry {
        ShortcutLauncherEntry(
            date: .now,
            configuration: ShortcutLauncherWidgetIntent(),
            profile: nil,
            recentEvent: nil
        )
    }

    func snapshot(for configuration: ShortcutLauncherWidgetIntent, in context: Context) async -> ShortcutLauncherEntry {
        makeEntry(for: configuration)
    }

    func timeline(for configuration: ShortcutLauncherWidgetIntent, in context: Context) async -> Timeline<ShortcutLauncherEntry> {
        let entry = makeEntry(for: configuration)
        // WidgetKit controls are updated by ControlCenter.reloadAllControls() when
        // state changes; this timeline only keeps the widget's date current.
        return Timeline(entries: [entry], policy: .after(Date().addingTimeInterval(3600)))
    }

    private func makeEntry(for configuration: ShortcutLauncherWidgetIntent) -> ShortcutLauncherEntry {
        let store = ShortcutStateStore.shared
        store.resolveTimedOutRunningProfiles()
        let profile = configuration.profile?.uuid.flatMap { store.profile(id: $0) }
        let event = profile.flatMap { id in store.events(limit: 1).first { $0.profileID == id.id } }
        return ShortcutLauncherEntry(date: .now, configuration: configuration, profile: profile, recentEvent: event)
    }
}

/// iOS 27 Home Screen widget.
/// When a person picks an Apple Shortcut in Edit Widget, `RunSystemShortcutIntent`
/// executes that shortcut directly from the widget button without opening any app.
/// Apple documents this intent specifically for widget buttons; Control Center
/// controls use Controls' notification-automation bridge instead.
struct ShortcutLauncherWidget: Widget {
    let kind: String = AppConstants.shortcutLauncherWidgetKind

    var body: some WidgetConfiguration {
        AppIntentConfiguration(
            kind: kind,
            intent: ShortcutLauncherWidgetIntent.self,
            provider: ShortcutLauncherProvider()
        ) { entry in
            ShortcutLauncherWidgetView(entry: entry)
                .containerBackground(.fill.tertiary, for: .widget)
        }
        .configurationDisplayName("Shortcut Launcher")
        .description("Run an Apple Shortcut directly, or display a live Controls shortcut profile.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge, .systemExtraLargePortrait])
    }
}

struct ShortcutLauncherWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: ShortcutLauncherEntry

    var body: some View {
        if let shortcut = entry.configuration.shortcut {
            directShortcutView(shortcut)
        } else if let profile = entry.profile {
            profileView(profile)
        } else {
            configurationHint
        }
    }

    @ViewBuilder
    private func directShortcutView(_ shortcut: SystemShortcut) -> some View {
        Button(intent: RunSystemShortcutIntent(shortcut: shortcut)) {
            VStack(alignment: .leading, spacing: 10) {
                Image(systemName: "command")
                    .font(.title2.weight(.semibold))
                    .symbolRenderingMode(.hierarchical)
                    .foregroundStyle(.tint)
                    .widgetAccentable()
                Text(shortcut.displayRepresentation.title)
                    .font(.headline)
                    .foregroundStyle(.primary)
                    .lineLimit(family == .systemSmall ? 2 : 3)
                if family != .systemSmall {
                    Text(String(localized: "Tap to run without opening an app"))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private func profileView(_ profile: ShortcutProfile) -> some View {
        let entity = ShortcutProfileEntity(
            id: profile.id.uuidString,
            name: profile.normalizedName,
            token: profile.token,
            symbolName: profile.activeSymbol
        )

        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: profile.activeSymbol)
                    .font(.title2.weight(.semibold))
                    .symbolRenderingMode(.hierarchical)
                    .foregroundStyle(profile.activeTint.systemColor)
                    .widgetAccentable()
                Spacer(minLength: 4)
                if family != .systemSmall {
                    Text(profile.state.displayName)
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(profile.activeTint.systemColor)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(.quaternary, in: Capsule())
                }
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(profile.normalizedName)
                    .font(.headline)
                    .foregroundStyle(.primary)
                    .lineLimit(2)
                Text(family == .systemSmall ? profile.compactValueText : profile.expandedValueText)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(family == .systemSmall ? 1 : 2)
            }

            if family == .systemLarge || family == .systemExtraLargePortrait {
                Divider()
                VStack(alignment: .leading, spacing: 6) {
                    Label("\(String(localized: "Runs")): \(profile.runCount)", systemImage: "number")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    if let event = entry.recentEvent {
                        Text(event.message)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(2)
                    }
                    Text(profile.token)
                        .font(.caption2.monospaced())
                        .foregroundStyle(.tertiary)
                        .lineLimit(1)
                }
            }

            Spacer(minLength: 0)

            if family != .systemSmall {
                Button(intent: RunShortcutButtonIntent(profile: entity)) {
                    Label(String(localized: "Run Shortcut"), systemImage: "play.fill")
                        .font(.caption.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .background(.quaternary, in: Capsule())
                }
                .buttonStyle(.plain)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }

    private var configurationHint: some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(systemName: "widget.medium")
                .font(.title2)
                .foregroundStyle(.secondary)
            Text(String(localized: "Choose a Shortcut"))
                .font(.headline)
            Text(String(localized: "Touch and hold the widget, then choose Edit Widget."))
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}

#Preview(as: .systemMedium) {
    ShortcutLauncherWidget()
} timeline: {
    ShortcutLauncherEntry(
        date: .now,
        configuration: ShortcutLauncherWidgetIntent(),
        profile: nil,
        recentEvent: nil
    )
}
