import SwiftUI

struct RootTabView: View {
    @State private var controlViewModel = ControlStoreViewModel()
    @State private var shortcutViewModel = ShortcutBridgeViewModel()

    var body: some View {
        MyControlsView(viewModel: controlViewModel, shortcutViewModel: shortcutViewModel)
    }
}
