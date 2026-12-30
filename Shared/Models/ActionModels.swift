import Foundation

enum ActionCategory: String, Codable, CaseIterable, Identifiable, Sendable {
    case device
    case productivity
    case clipboard
    case text
    case files
    case media
    case network
    case time
    case utilities
    case logic
    case automation

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .device: String(localized: "Device")
        case .productivity: String(localized: "Productivity")
        case .clipboard: String(localized: "Clipboard")
        case .text: String(localized: "Text")
        case .files: String(localized: "Files")
        case .media: String(localized: "Media")
        case .network: String(localized: "Network")
        case .time: String(localized: "Time")
        case .utilities: String(localized: "Utilities")
        case .logic: String(localized: "Logic")
        case .automation: String(localized: "Automation")
        }
    }

    var systemImage: String {
        switch self {
        case .device: "iphone"
        case .productivity: "checklist"
        case .clipboard: "doc.on.clipboard"
        case .text: "textformat"
        case .files: "folder.fill"
        case .media: "music.note"
        case .network: "network"
        case .time: "clock.fill"
        case .utilities: "function"
        case .logic: "arrow.triangle.branch"
        case .automation: "gearshape.fill"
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
        case .conditional: String(localized: "Conditional")
        case .foregroundOnly: String(localized: "Opens App")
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

    // Clipboard and text processing
    case readClipboard
    case uppercase
    case lowercase
    case titleCase
    case trimWhitespace
    case removeLineBreaks
    case sortLines
    case removeDuplicateLines
    case reverseLines
    case wordCount
    case characterCount
    case findReplace
    case urlEncode
    case urlDecode
    case base64Encode
    case base64Decode
    case formatJSON
    case minifyJSON
    case slugify
    case extractEmails
    case extractURLs
    case cleanTrackingParameters
    case addLineNumbers
    case markdownBullets
    case markdownQuote

    // Date, time, and identifiers
    case copyCurrentDate
    case copyCurrentTime
    case copyTimestamp
    case generateUUID
    case daysUntilDate

    // App-owned storage and reusable state
    case appendScratchpad
    case readScratchpad
    case clearScratchpad
    case readTextFile
    case incrementCounter
    case setVariable
    case getVariable
    case toggleBooleanFlag

    // Calculations and conversions
    case percentage
    case roundNumber
    case convertDistance
    case convertTemperature
    case coinFlip
    case rollDice
    case sha256Hash
    case triggerShortcutProfile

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
    var runOnlyWhenOutputEquals: String?

    init(
        id: UUID = UUID(),
        kind: ActionKind,
        parameters: [String: String] = [:],
        runOnlyWhenStateMatches: Bool? = nil,
        runOnlyWhenOutputEquals: String? = nil
    ) {
        self.id = id
        self.kind = kind
        self.parameters = parameters
        self.runOnlyWhenStateMatches = runOnlyWhenStateMatches
        self.runOnlyWhenOutputEquals = runOnlyWhenOutputEquals
    }
}

struct ActionExecutionResult: Sendable {
    let succeeded: Bool
    let summary: String
    let outputValue: String?
}
