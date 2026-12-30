import SwiftData
import SwiftUI

/// iOS 27 root navigation using the system's floating Liquid Glass tab bar.
/// The tab bar minimizes while scrolling and adapts into a sidebar on iPad.
struct RootTabView: View {
    @State private var viewModel = ControlStoreViewModel()
    @State private var shortcutViewModel = ShortcutBridgeViewModel()
    @State private var selectedTab: AppTab = .controls
    @AppStorage("controls.introduction.version") private var introductionVersion = ""
    @State private var isShowingIntroduction = false

    private enum AppTab: Hashable {
        case controls
        case shortcuts
        case library
        case settings
    }

    private var currentVersion: String {
        let info = Bundle.main.infoDictionary ?? [:]
        let marketingVersion = info["CFBundleShortVersionString"] as? String ?? "1.0"
        let buildVersion = info["CFBundleVersion"] as? String ?? marketingVersion
        return "\(marketingVersion) (\(buildVersion))"
    }

    var body: some View {
        TabView(selection: $selectedTab) {
            Tab("Controls", systemImage: "switch.2", value: AppTab.controls) {
                MyControlsView(viewModel: viewModel)
            }
            Tab("Shortcuts", systemImage: "command", value: AppTab.shortcuts) {
                ShortcutsView(viewModel: shortcutViewModel)
            }
            Tab("Actions", systemImage: "function", value: AppTab.library) {
                ActionLibraryView()
            }
            Tab("Settings", systemImage: "gearshape", value: AppTab.settings) {
                SettingsView(viewModel: viewModel, shortcutViewModel: shortcutViewModel, showsDoneButton: false)
            }
        }
        .tabBarMinimizeBehavior(.onScrollDown)
        .tabViewStyle(.sidebarAdaptable)
        .alert(String(localized: "Action Error"), isPresented: Binding(
            get: { viewModel.errorMessage != nil },
            set: { if !$0 { viewModel.errorMessage = nil } }
        )) {
            Button(String(localized: "OK"), role: .cancel) { viewModel.errorMessage = nil }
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
