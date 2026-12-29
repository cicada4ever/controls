import SwiftData
import SwiftUI

@main
struct ControlCenterBuilderApp: App {
    private let container: ModelContainer?
    private let initializationError: String?

    init() {
        do {
            self.container = try SwiftDataStore.makeSharedContainer()
            self.initializationError = nil
        } catch {
            self.container = nil
            self.initializationError = error.localizedDescription
        }
    }

    var body: some Scene {
        WindowGroup {
            if let container {
                RootTabView()
                    .modelContainer(container)
            } else {
                ContentUnavailableView(
                    "Storage Unavailable",
                    systemImage: "externaldrive.badge.exclamationmark",
                    description: Text(initializationError ?? "Could not open shared App Group storage.")
                )
            }
        }
    }
}
