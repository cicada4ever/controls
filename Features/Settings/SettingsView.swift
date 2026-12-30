import SwiftUI
@preconcurrency import UserNotifications

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @Bindable var viewModel: ControlStoreViewModel
    var shortcutViewModel: ShortcutBridgeViewModel?
    var showsDoneButton: Bool = true

    @State private var notificationStatus = "Checking…"
    @State private var savedFiles: [URL] = []
    @State private var isShowingSetupGuide = false

    private var shortcutProfileCount: Int {
        if let shortcutViewModel {
            return shortcutViewModel.snapshot.profiles.count
        }
        return ShortcutStateStore.shared.profiles().count
    }

    private var shortcutEventCount: Int {
        if let shortcutViewModel {
            return shortcutViewModel.snapshot.events.count
        }
        return ShortcutStateStore.shared.events(limit: 80).count
    }

    private var appVersion: String {
        let info = Bundle.main.infoDictionary ?? [:]
        let marketingVersion = info["CFBundleShortVersionString"] as? String ?? "1.0"
        let buildVersion = info["CFBundleVersion"] as? String ?? marketingVersion
        return "\(marketingVersion) (\(buildVersion))"
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack(spacing: 14) {
                        Image(systemName: "switch.2")
                            .font(.title2.weight(.semibold))
                            .symbolRenderingMode(.hierarchical)
                            .foregroundStyle(.tint)
                            .frame(width: 48, height: 48)
                            .glassEffect(LiquidGlassMaterial.regular, in: .rect(cornerRadius: 14))
                            .accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(String(localized: "Controls"))
                                .font(.headline)
                            Text(String(localized: "Version \(appVersion)"))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Image(systemName: "app.connected.to.app.below.fill")
                            .font(.title3)
                            .foregroundStyle(.green)
                            .accessibilityHidden(true)
                    }
                }

                Section(String(localized: "Add to Control Center")) {
                    Text(String(localized: "Open Control Center, touch and hold, then choose Add a Control. Pick a saved control or a Shortcuts profile, then resize the tile to small, medium, or large."))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    Button(String(localized: "Reload All Controls"), systemImage: "arrow.clockwise") {
                        viewModel.reloadControlCenter()
                    }
                    .buttonStyle(.glass)
                }

                Section(String(localized: "Shortcuts Bridge")) {
                    LabeledContent(String(localized: "Profiles"), value: "\(shortcutProfileCount)")
                    LabeledContent(String(localized: "Recent Events"), value: "\(shortcutEventCount)")
                    Button {
                        isShowingSetupGuide = true
                    } label: {
                        Label(String(localized: "Open Setup Guide"), systemImage: "questionmark.circle")
                    }
                    .buttonStyle(.glass)
                    Button(String(localized: "Refresh Shortcut Controls"), systemImage: "arrow.triangle.2.circlepath") {
                        ShortcutBridge.reloadShortcutControls()
                        shortcutViewModel?.refresh()
                    }
                }

                Section(String(localized: "Notifications")) {
                    LabeledContent(String(localized: "Permission"), value: notificationStatus)
                    Button(String(localized: "Request Notification Permission")) {
                        Task {
                            _ = try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])
                            await refreshNotificationStatus()
                            await shortcutViewModel?.refreshNotificationStatus()
                        }
                    }
                    .buttonStyle(.glass)
                    Text(String(localized: "Notifications deliver the trigger token that lets a Shortcuts automation run your shortcut from Control Center without opening Controls."))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                if !savedFiles.isEmpty {
                    Section(String(localized: "Saved Files")) {
                        ForEach(savedFiles, id: \.self) { url in
                            ShareLink(item: url) {
                                Label(url.lastPathComponent, systemImage: "doc.text")
                            }
                        }
                    }
                }

                Section(String(localized: "Platform Notes")) {
                    Text(String(localized: "Apple documents RunSystemShortcutIntent for widget buttons, where iOS 27 can run a chosen Apple Shortcut directly. Control Center controls use Controls' official notification-automation bridge: the control posts a token, your Shortcuts automation runs your shortcut, and Controls' Set Shortcut Control State action updates the tile's live state. Controls never reads a shortcut's internal actions or parameters."))
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle(String(localized: "Settings"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                if showsDoneButton {
                    ToolbarItem(placement: .confirmationAction) {
                        Button(String(localized: "Done")) { dismiss() }
                    }
                }
            }
            .sheet(isPresented: $isShowingSetupGuide) {
                ShortcutSetupGuideView(profile: nil)
            }
            .task {
                await refreshNotificationStatus()
                loadSavedFiles()
                shortcutViewModel?.refresh()
            }
        }
    }

    private func refreshNotificationStatus() async {
        let settings = await UNUserNotificationCenter.current().notificationSettings()
        notificationStatus = switch settings.authorizationStatus {
        case .authorized: String(localized: "Authorized")
        case .provisional: String(localized: "Provisional")
        case .denied: String(localized: "Denied")
        case .ephemeral: String(localized: "Ephemeral")
        case .notDetermined: String(localized: "Not Determined")
        @unknown default: String(localized: "Unknown")
        }
    }

    private func loadSavedFiles() {
        guard let dir = AppConstants.sharedFilesDirectory else { return }
        savedFiles = ((try? FileManager.default.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil)) ?? [])
            .sorted { $0.lastPathComponent < $1.lastPathComponent }
    }
}
