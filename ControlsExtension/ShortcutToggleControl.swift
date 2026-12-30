import AppIntents
import SwiftUI
import WidgetKit

struct ShortcutToggleValue: Sendable {
    let profile: ShortcutProfile?
    let fallbackName: String
}

struct ShortcutToggleValueProvider: AppIntentControlValueProvider {
    func previewValue(configuration: SelectShortcutControlIntent) -> ShortcutToggleValue {
        let profile = configuration.profile?.uuid.flatMap { ShortcutStateStore.shared.profile(id: $0) }
        return ShortcutToggleValue(
            profile: profile,
            fallbackName: configuration.profile?.name ?? String(localized: "Shortcut Toggle")
        )
    }

    func currentValue(configuration: SelectShortcutControlIntent) async throws -> ShortcutToggleValue {
        let store = ShortcutStateStore.shared
        store.resolveTimedOutRunningProfiles()
        let profile = configuration.profile?.uuid.flatMap { store.profile(id: $0) }
        return ShortcutToggleValue(
            profile: profile,
            fallbackName: configuration.profile?.name ?? String(localized: "Shortcut Toggle")
        )
    }
}

/// A two-state Control Center toggle driven by the live state of a shortcut profile.
/// Turning it on triggers the person's Shortcuts automation; turning it off resets
/// the state and delivers a stop-token notification for optional cancellation.
struct ShortcutToggleControl: ControlWidget {
    var body: some ControlWidgetConfiguration {
        AppIntentControlConfiguration(
            kind: AppConstants.shortcutToggleControlKind,
            provider: ShortcutToggleValueProvider()
        ) { value in
            let profile = value.profile
            let name = profile?.normalizedName ?? value.fallbackName
            let isOn = profile?.isActiveToggleState ?? false
            let entity = ShortcutProfileEntity(
                id: profile?.id.uuidString ?? "",
                name: name,
                token: profile?.token ?? "",
                symbolName: profile?.activeSymbol ?? "command"
            )

            ControlWidgetToggle(
                name,
                isOn: isOn,
                action: SetShortcutToggleIntent(profile: entity)
            ) { active in
                let symbol = active ? (profile?.activeSymbol ?? "checkmark.circle.fill") : (profile?.symbolName ?? "circle")
                let label = active
                    ? (profile?.compactValueText ?? String(localized: "Running"))
                    : String(localized: "Ready")
                Label(label, systemImage: symbol)
                    .controlWidgetStatus(LocalizedStringResource(stringLiteral: profile?.momentaryStatus ?? name))
                    .controlWidgetActionHint(LocalizedStringResource(stringLiteral: "\(String(localized: "Toggle")) \(name)"))
            }
            .tint(profile?.activeTint.systemColor)
            .privacySensitive(profile?.requiresAuthentication ?? false)
        }
        .displayName("Shortcut Toggle")
        .description("Start or stop a Shortcuts automation from Control Center with dynamic state.")
        .promptsForUserConfiguration()
    }
}
