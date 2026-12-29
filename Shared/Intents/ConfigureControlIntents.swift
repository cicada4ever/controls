import AppIntents
import Foundation

struct SelectButtonControlIntent: ControlConfigurationIntent {
    static let title: LocalizedStringResource = "Select Button Control"
    static let description = IntentDescription("Choose a saved button control from Controls.")

    @Parameter(title: "Control")
    var control: ButtonControlEntity?
}

struct SelectToggleControlIntent: ControlConfigurationIntent {
    static let title: LocalizedStringResource = "Select Toggle Control"
    static let description = IntentDescription("Choose a saved toggle control from Controls.")

    @Parameter(title: "Control")
    var control: ToggleControlEntity?
}
