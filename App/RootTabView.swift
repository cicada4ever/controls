import SwiftUI

struct RootTabView: View {
    @State private var viewModel = ControlStoreViewModel()
    @AppStorage("controls.introduction.version") private var introductionVersion = ""
    @State private var isShowingIntroduction = false

    private var currentVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
    }

    var body: some View {
        MyControlsView(viewModel: viewModel)
            .alert("Action Error", isPresented: Binding(
                get: { viewModel.errorMessage != nil },
                set: { if !$0 { viewModel.errorMessage = nil } }
            )) {
                Button("OK", role: .cancel) { viewModel.errorMessage = nil }
            } message: {
                Text(viewModel.errorMessage ?? "")
            }
            .fullScreenCover(isPresented: $isShowingIntroduction) {
                IntroductionView {
                    introductionVersion = currentVersion
                    isShowingIntroduction = false
                }
            }
            .task {
                if introductionVersion != currentVersion {
                    isShowingIntroduction = true
                }
            }
    }
}
