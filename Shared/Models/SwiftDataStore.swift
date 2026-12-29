import Foundation
import SwiftData

enum SwiftDataStore {
    static func makeSharedContainer() throws -> ModelContainer {
        let schema = Schema([ControlConfig.self])
        let configuration: ModelConfiguration

        if let groupURL = AppConstants.sharedContainerURL {
            let storeURL = groupURL.appendingPathComponent(AppConstants.storeFilename)
            configuration = ModelConfiguration(schema: schema, url: storeURL, cloudKitDatabase: .none)
        } else {
            configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false, cloudKitDatabase: .none)
        }

        return try ModelContainer(for: schema, configurations: [configuration])
    }

    static func makePreviewContainer() throws -> ModelContainer {
        let schema = Schema([ControlConfig.self])
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        let container = try ModelContainer(for: schema, configurations: [configuration])

        let context = ModelContext(container)
        let sampleButton = ControlConfig(
            name: "Copy Email",
            template: .button,
            symbolName: "doc.on.clipboard",
            statusLabel: "Ready",
            actionHint: "Copy text",
            actions: [
                ConfiguredAction(kind: .copyText, parameters: ["text": "hello@example.com"])
            ]
        )
        let sampleToggle = ControlConfig(
            name: "Focus Timer",
            template: .toggle,
            symbolName: "timer",
            offSymbolName: "timer",
            onLabel: "Running",
            offLabel: "Stopped",
            actionHint: "Toggle timer",
            actions: [
                ConfiguredAction(kind: .startTimer, parameters: ["minutes": "25"], runOnlyWhenStateMatches: true),
                ConfiguredAction(kind: .stopTimer, parameters: [:], runOnlyWhenStateMatches: false)
            ]
        )
        context.insert(sampleButton)
        context.insert(sampleToggle)
        try? context.save()
        return container
    }

    static func fetchAllSnapshots() -> [ControlConfigSnapshot] {
        guard let container = try? makeSharedContainer() else { return [] }
        let context = ModelContext(container)
        let descriptor = FetchDescriptor<ControlConfig>(sortBy: [SortDescriptor(\.updatedAt, order: .reverse)])
        let items = (try? context.fetch(descriptor)) ?? []
        return items.map(ControlConfigSnapshot.init(from:))
    }

    static func fetchSnapshot(id: UUID) -> ControlConfigSnapshot? {
        guard let container = try? makeSharedContainer() else { return nil }
        let context = ModelContext(container)
        let predicate = #Predicate<ControlConfig> { $0.id == id }
        let descriptor = FetchDescriptor<ControlConfig>(predicate: predicate)
        return (try? context.fetch(descriptor).first).map(ControlConfigSnapshot.init(from:))
    }

    static func updateControlState(
        id: UUID,
        isOn: Bool?,
        statusMessage: String
    ) {
        guard let container = try? makeSharedContainer() else { return }
        let context = ModelContext(container)
        let predicate = #Predicate<ControlConfig> { $0.id == id }
        let descriptor = FetchDescriptor<ControlConfig>(predicate: predicate)
        guard let model = try? context.fetch(descriptor).first else { return }
        if let isOn {
            model.isOn = isOn
        }
        model.lastStatusMessage = statusMessage
        model.lastRunAt = .now
        model.updatedAt = .now
        try? context.save()
    }
}
