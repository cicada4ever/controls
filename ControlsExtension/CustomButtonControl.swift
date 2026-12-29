import AppIntents
import SwiftUI
import WidgetKit

struct ButtonControlValue: Sendable {
    let controlID: UUID?
    let title: String
    let subtitle: String
    let symbolName: String
    let actionHint: String
}

struct CustomButtonValueProvider: AppIntentControlValueProvider {
    func previewValue(configuration: SelectButtonControlIntent) -> ButtonControlValue {
        if let control = configuration.control {
            return ButtonControlValue(
                controlID: control.id,
                title: control.name,
                subtitle: "Ready",
                symbolName: control.symbolName,
                actionHint: "Run control"
            )
        }
        return ButtonControlValue(
            controlID: nil,
            title: "Custom Button",
            subtitle: "Configure",
            symbolName: "bolt.fill",
            actionHint: "Run control"
        )
    }

    func currentValue(configuration: SelectButtonControlIntent) async throws -> ButtonControlValue {
        guard let id = configuration.control?.id,
              let snapshot = SwiftDataStore.fetchSnapshot(id: id) else {
            return previewValue(configuration: configuration)
        }
        let subtitle = snapshot.lastStatusMessage.isEmpty ? snapshot.statusLabel : snapshot.lastStatusMessage
        return ButtonControlValue(
            controlID: snapshot.id,
            title: snapshot.name,
            subtitle: subtitle,
            symbolName: snapshot.symbolName,
            actionHint: snapshot.actionHint
        )
    }
}

struct CustomButtonControl: ControlWidget {
    var body: some ControlWidgetConfiguration {
        AppIntentControlConfiguration(
            kind: AppConstants.buttonControlKind,
            provider: CustomButtonValueProvider()
        ) { value in
            ControlWidgetButton(
                action: RunCustomButtonIntent(controlID: value.controlID ?? UUID())
            ) {
                Label(value.title, systemImage: value.symbolName)
            } actionLabel: { isRunning in
                if isRunning {
                    Text("Running…")
                } else if !value.subtitle.isEmpty {
                    Text(value.subtitle)
                }
            }
            .controlWidgetActionHint(Text(value.actionHint))
        }
        .displayName("Custom Button")
        .description("Runs a saved one-tap control from Controls.")
        .promptsForUserConfiguration()
    }
}
