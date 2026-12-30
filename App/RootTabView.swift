import SwiftUI

struct RootTabView: View {
    @State private var viewModel = ControlStoreViewModel()
    @AppStorage("controls.introduction.version") private var introductionVersion = ""
    @State private var isShowingIntroduction = false

    private var currentVersion: String {
        let info = Bundle.main.infoDictionary ?? [:]
        let marketingVersion = info["CFBundleShortVersionString"] as? String ?? "1.0"
        let buildVersion = info["CFBundleVersion"] as? String ?? marketingVersion
        return "\(marketingVersion) (\(buildVersion))"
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
