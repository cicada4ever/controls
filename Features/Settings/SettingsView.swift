import SwiftUI
@preconcurrency import UserNotifications

struct SettingsView: View {
    @Bindable var viewModel: ControlStoreViewModel
    @State private var notificationStatus = "Checking…"
    @State private var savedFiles: [URL] = []

    var body: some View {
        NavigationStack {
            Form {
                Section("How to Add Controls") {
                    LabeledContent("1", value: "Swipe down to open Control Center.")
                    LabeledContent("2", value: "Touch and hold an empty area, then tap Add a Control.")
                    LabeledContent("3", value: "Search for Controls and pick Button or Toggle.")
                    LabeledContent("4", value: "Tap the added control to choose your saved configuration.")
                }

                Section("Control Center Sync") {
                    Button("Reload All Controls", systemImage: "arrow.clockwise") {
                        viewModel.reloadControlCenter()
                    }
                }

                Section("Notifications") {
                    LabeledContent("Permission", value: notificationStatus)
                    Button("Request Notification Permission") {
                        Task {
                            _ = try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])
                            await refreshNotificationStatus()
                        }
                    }
                }

                if !savedFiles.isEmpty {
                    Section("Action Files") {
                        ForEach(savedFiles, id: \.self) { url in
                            ShareLink(item: url) {
                                Label(url.lastPathComponent, systemImage: "doc.text")
                            }
                        }
                    }
                }

                Section("Capabilities & Limits") {
                    Text("Controls execute through Apple's public App Intents and WidgetKit APIs. System settings such as Wi-Fi, Bluetooth, Focus, and private third-party app actions cannot be toggled directly.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Settings")
            .task {
                await refreshNotificationStatus()
                loadSavedFiles()
            }
        }
    }

    private func refreshNotificationStatus() async {
        let settings = await UNUserNotificationCenter.current().notificationSettings()
        notificationStatus = switch settings.authorizationStatus {
        case .authorized: "Authorized"
        case .provisional: "Provisional"
        case .denied: "Denied"
        case .ephemeral: "Ephemeral"
        case .notDetermined: "Not Determined"
        @unknown default: "Unknown"
        }
    }

    private func loadSavedFiles() {
        guard let dir = AppConstants.sharedFilesDirectory else { return }
        savedFiles = ((try? FileManager.default.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil)) ?? [])
            .sorted { $0.lastPathComponent < $1.lastPathComponent }
    }
}
