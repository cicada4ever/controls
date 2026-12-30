import SwiftUI
import WidgetKit

@main
struct ControlsBundle: WidgetBundle {
    var body: some Widget {
        CustomButtonControl()
        CustomToggleControl()
        ShortcutButtonControl()
        ShortcutToggleControl()
        ShortcutLauncherWidget()
    }
}
