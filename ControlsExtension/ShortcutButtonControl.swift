import AppIntents
import SwiftUI
import WidgetKit

struct ShortcutButtonValue: Sendable {
    let profile: ShortcutProfile?
    let fallbackName: String
}

struct ShortcutButtonValueProvider: AppIntentControlValueProvider {
    func previewValue(configuration: SelectShortcutControlIntent) -> ShortcutButtonValue {
        let profile = configuration.profile?.uuid.flatMap { ShortcutStateStore.shared.profile(id: $0) }
        return ShortcutButtonValue(
            profile: profile,
            fallbackName: configuration.profile?.name ?? String(localized: "Shortcut Button")
        )
    }

    func currentValue(configuration: SelectShortcutControlIntent) async throws -> ShortcutButtonValue {
        let store = ShortcutStateStore.shared
        store.resolveTimedOutRunningProfiles()
        let profile = configuration.profile?.uuid.flatMap { store.profile(id: $0) }
        return ShortcutButtonValue(
            profile: profile,
            fallbackName: configuration.profile?.name ?? String(localized: "Shortcut Button")
        )
    }
}

/// A dynamically sized, dynamically stateful Control Center button for a shortcut profile.
/// Control Center renders this template at small, medium, and large tile sizes;
/// the value provider reads the latest state from the shared App Group container.
struct ShortcutButtonControl: ControlWidget {
    var body: some ControlWidgetConfiguration {
        AppIntentControlConfiguration(
            kind: AppConstants.shortcutButtonControlKind,
            provider: ShortcutButtonValueProvider()
        ) { value in
            let profile = value.profile
            let name = profile?.normalizedName ?? value.fallbackName
            let symbol = profile?.activeSymbol ?? "command"
            let status = profile?.compactValueText ?? String(localized: "Choose a profile")
            let entity = ShortcutProfileEntity(
                id: profile?.id.uuidString ?? "",
                name: name,
                token: profile?.token ?? "",
                symbolName: symbol
            )

            ControlWidgetButton(
                action: RunShortcutButtonIntent(profile: entity)
            ) {
                Label(name, systemImage: symbol)
                    .controlWidgetActionHint(LocalizedStringResource(stringLiteral: "\(String(localized: "Run")) \(name)"))
                    .controlWidgetStatus(LocalizedStringResource(stringLiteral: profile?.momentaryStatus ?? name))
            } actionLabel: { isRunning in
                if isRunning || profile?.state == .running {
                    Label(String(localized: "Running"), systemImage: "arrow.triangle.2.circlepath")
                } else {
                    Label(status, systemImage: symbol)
                }
            }
            .tint(profile?.activeTint.systemColor)
            .privacySensitive(profile?.requiresAuthentication ?? false)
        }
        .displayName("Shortcut Button")
        .description("Run a Shortcuts automation from Control Center with live state and without opening an app.")
        .promptsForUserConfiguration()
    }
}
