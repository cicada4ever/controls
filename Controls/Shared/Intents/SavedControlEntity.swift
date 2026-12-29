import AppIntents
import Foundation

struct ButtonControlEntity: AppEntity, Identifiable, Sendable {
    static let typeDisplayRepresentation = TypeDisplayRepresentation(name: "Button Control")
    static let defaultQuery = ButtonControlQuery()

    let id: UUID
    let name: String
    let symbolName: String

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(
            title: "\(name)",
            subtitle: "Button",
            image: .init(systemName: symbolName)
        )
    }
}

struct ToggleControlEntity: AppEntity, Identifiable, Sendable {
    static let typeDisplayRepresentation = TypeDisplayRepresentation(name: "Toggle Control")
    static let defaultQuery = ToggleControlQuery()

    let id: UUID
    let name: String
    let symbolName: String

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(
            title: "\(name)",
            subtitle: "Toggle",
            image: .init(systemName: symbolName)
        )
    }
}

struct ButtonControlQuery: EntityQuery {
    func entities(for identifiers: [UUID]) async throws -> [ButtonControlEntity] {
        let all = SwiftDataStore.fetchAllSnapshots().filter { $0.template == .button }
        let set = Set(identifiers)
        return all
            .filter { set.contains($0.id) }
            .map { ButtonControlEntity(id: $0.id, name: $0.name, symbolName: $0.symbolName) }
    }

    func suggestedEntities() async throws -> [ButtonControlEntity] {
        SwiftDataStore.fetchAllSnapshots()
            .filter { $0.template == .button }
            .map { ButtonControlEntity(id: $0.id, name: $0.name, symbolName: $0.symbolName) }
    }
}

struct ToggleControlQuery: EntityQuery {
    func entities(for identifiers: [UUID]) async throws -> [ToggleControlEntity] {
        let all = SwiftDataStore.fetchAllSnapshots().filter { $0.template == .toggle }
        let set = Set(identifiers)
        return all
            .filter { set.contains($0.id) }
            .map { ToggleControlEntity(id: $0.id, name: $0.name, symbolName: $0.symbolName) }
    }

    func suggestedEntities() async throws -> [ToggleControlEntity] {
        SwiftDataStore.fetchAllSnapshots()
            .filter { $0.template == .toggle }
            .map { ToggleControlEntity(id: $0.id, name: $0.name, symbolName: $0.symbolName) }
    }
}
