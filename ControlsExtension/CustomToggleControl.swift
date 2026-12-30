import AppIntents
import SwiftUI
import WidgetKit

struct ToggleControlValue: Sendable {
    let controlID: UUID?
    let title: String
    let isOn: Bool
    let onSymbol: String
    let offSymbol: String
    let onLabel: String
    let offLabel: String
    let actionHint: String
    let tint: ControlTintOption
    let requiresAuthentication: Bool
}

struct CustomToggleValueProvider: AppIntentControlValueProvider {
    func previewValue(configuration: SelectToggleControlIntent) -> ToggleControlValue {
        ToggleControlValue(
            controlID: configuration.control?.id,
            title: configuration.control?.name ?? String(localized: "Custom Toggle"),
            isOn: false,
            onSymbol: configuration.control?.symbolName ?? "switch.2",
            offSymbol: configuration.control?.symbolName ?? "switch.2",
            onLabel: "On",
            offLabel: "Off",
            actionHint: String(localized: "Toggle control"),
            tint: .accent,
            requiresAuthentication: false
        )
    }

    func currentValue(configuration: SelectToggleControlIntent) async throws -> ToggleControlValue {
        guard let id = configuration.control?.id,
              let snapshot = SwiftDataStore.fetchSnapshot(id: id) else {
            return previewValue(configuration: configuration)
        }
        return ToggleControlValue(
            controlID: snapshot.id,
            title: snapshot.name,
            isOn: snapshot.isOn,
            onSymbol: snapshot.symbolName,
            offSymbol: snapshot.offSymbolName,
            onLabel: snapshot.onLabel,
            offLabel: snapshot.offLabel,
            actionHint: snapshot.actionHint,
            tint: snapshot.tint,
            requiresAuthentication: snapshot.requiresUnlock
        )
    }
}

struct CustomToggleControl: ControlWidget {
    var body: some ControlWidgetConfiguration {
        AppIntentControlConfiguration(
            kind: AppConstants.toggleControlKind,
            provider: CustomToggleValueProvider()
        ) { value in
            ControlWidgetToggle(
                value.title,
                isOn: value.isOn,
                action: SetCustomToggleIntent(controlID: value.controlID ?? UUID())
            ) { isOn in
                Label(
                    isOn ? value.onLabel : value.offLabel,
                    systemImage: isOn ? value.onSymbol : value.offSymbol
                )
                .controlWidgetActionHint(LocalizedStringResource(stringLiteral: value.actionHint))
                .controlWidgetStatus(LocalizedStringResource(stringLiteral: isOn ? value.onLabel : value.offLabel))
            }
            .tint(isOnTint(value))
            .privacySensitive(value.requiresAuthentication)
        }
        .displayName("Custom Toggle")
        .description("Runs a saved ON/OFF control from Controls.")
        .promptsForUserConfiguration()
    }

    private func isOnTint(_ value: ToggleControlValue) -> Color {
        value.isOn ? value.tint.systemColor : .secondary
    }
}
