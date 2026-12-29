import SwiftUI

struct RootTabView: View {
    @State private var viewModel = ControlStoreViewModel()

    var body: some View {
        TabView {
            Tab("My Controls", systemImage: "switch.2") {
                MyControlsView(viewModel: viewModel)
            }
            Tab("Actions", systemImage: "bolt.fill") {
                ActionLibraryView(viewModel: viewModel)
            }
            Tab("Settings", systemImage: "gearshape") {
                SettingsView(viewModel: viewModel)
            }
        }
        .alert("Action Error", isPresented: Binding(
            get: { viewModel.errorMessage != nil },
            set: { if !$0 { viewModel.errorMessage = nil } }
        )) {
            Button("OK", role: .cancel) {
                viewModel.errorMessage = nil
            }
        } message: {
            Text(viewModel.errorMessage ?? "")
        }
    }
}
