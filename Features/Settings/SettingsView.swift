import SwiftUI
@preconcurrency import UserNotifications

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @Bindable var viewModel: ControlStoreViewModel
    @State private var notificationStatus = "Checking…"
    @State private var savedFiles: [URL] = []

    var body: some View {
        NavigationStack {
            Form {
                Section("Add to Control Center") {
                    Text("Open Control Center, touch and hold, then choose Add a Control.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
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
                    Section("Saved Files") {
                        ForEach(savedFiles, id: \.self) { url in
                            ShareLink(item: url) {
                                Label(url.lastPathComponent, systemImage: "doc.text")
                            }
                        }
                    }
                }
                Section("About Shortcuts") {
                    Text("iOS does not provide apps with a public API to browse or run arbitrary shortcuts from a person's Shortcuts library. Apple's RunSystemShortcutIntent is restricted to widget buttons; it cannot power an in-app runner or a Control Center control. Controls currently runs its own supported actions through App Intents.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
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
