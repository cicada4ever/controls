import Foundation

enum ActionCategory: String, Codable, CaseIterable, Identifiable, Sendable {
    case device
    case productivity
    case text
    case files
    case media
    case network
    case utilities
    case automation

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .device: String(localized: "Device")
        case .productivity: String(localized: "Productivity")
        case .text: String(localized: "Text")
        case .files: String(localized: "Files")
        case .media: String(localized: "Media")
        case .network: String(localized: "Network")
        case .utilities: String(localized: "Utilities")
        case .automation: String(localized: "Automation")
        }
    }

    var systemImage: String {
        switch self {
        case .device: "iphone"
        case .productivity: "timer"
        case .text: "doc.on.clipboard"
        case .files: "folder"
        case .media: "music.note"
        case .network: "network"
        case .utilities: "function"
        case .automation: "gearshape.2"
        }
    }
}

enum BackgroundSupport: String, Codable, Sendable {
    case supported
    case conditional
    case foregroundOnly

    var badgeText: String {
        switch self {
        case .supported: String(localized: "Background")
        case .conditional: String(localized: "OS-Dependent")
        case .foregroundOnly: String(localized: "May Open App")
        }
    }
}

enum ActionKind: String, Codable, CaseIterable, Identifiable, Sendable {
    case hapticPulse
    case startTimer
    case stopTimer
    case copyText
    case saveTextFile
    case mediaPlayPause
    case httpRequest
    case randomNumber
    case calculateExpression
    case localNotification
    case openURLScheme

    var id: String { rawValue }
}

struct ActionParameterSpec: Identifiable, Hashable, Sendable {
    let key: String
    let label: String
    let placeholder: String
    let defaultValue: String
    let isRequired: Bool

    var id: String { key }
}

struct ActionDefinition: Identifiable, Hashable, Sendable {
    let kind: ActionKind
    let title: String
    let summary: String
    let category: ActionCategory
    let systemImage: String
    let backgroundSupport: BackgroundSupport
    let isDestructive: Bool
    let limitationNote: String?
    let parameters: [ActionParameterSpec]

    var id: ActionKind { kind }
}

struct ConfiguredAction: Identifiable, Codable, Hashable, Sendable {
    var id: UUID
    var kind: ActionKind
    var parameters: [String: String]
    var runOnlyWhenStateMatches: Bool?

    init(
        id: UUID = UUID(),
        kind: ActionKind,
        parameters: [String: String] = [:],
        runOnlyWhenStateMatches: Bool? = nil
    ) {
        self.id = id
        self.kind = kind
        self.parameters = parameters
        self.runOnlyWhenStateMatches = runOnlyWhenStateMatches
    }
}

struct ActionExecutionResult: Sendable {
    let succeeded: Bool
    let summary: String
    let outputValue: String?
}
