import Foundation

enum ActionRegistry {
    static let all: [ActionDefinition] = [
        ActionDefinition(
            kind: .hapticPulse,
            title: String(localized: "Haptic Feedback"),
            summary: String(localized: "Triggers a subtle device haptic when available."),
            category: .device,
            systemImage: "iphone.radiowaves.left.and.right",
            backgroundSupport: .conditional,
            isDestructive: false,
            limitationNote: String(localized: "Haptics may be suppressed while locked or in extension contexts."),
            parameters: []
        ),
        ActionDefinition(
            kind: .startTimer,
            title: String(localized: "Start Timer"),
            summary: String(localized: "Saves an app-owned countdown timestamp and schedules a local notification."),
            category: .productivity,
            systemImage: "timer",
            backgroundSupport: .supported,
            isDestructive: false,
            limitationNote: String(localized: "Manages an app-owned timer; does not replace Clock app private timers."),
            parameters: [
                ActionParameterSpec(key: "minutes", label: "Duration (minutes)", placeholder: "25", defaultValue: "25", isRequired: true),
                ActionParameterSpec(key: "label", label: "Label", placeholder: "Focus", defaultValue: "Focus", isRequired: false)
            ]
        ),
        ActionDefinition(
            kind: .stopTimer,
            title: String(localized: "Stop Timer"),
            summary: String(localized: "Clears the active app-owned timer and pending notification."),
            category: .productivity,
            systemImage: "stop.circle",
            backgroundSupport: .supported,
            isDestructive: false,
            limitationNote: nil,
            parameters: []
        ),
        ActionDefinition(
            kind: .copyText,
            title: String(localized: "Copy Text"),
            summary: String(localized: "Copies configured text to the system clipboard. Supports {{output}} from a prior step."),
            category: .text,
            systemImage: "doc.on.clipboard",
            backgroundSupport: .conditional,
            isDestructive: false,
            limitationNote: String(localized: "iOS may restrict background clipboard writes depending on lock state."),
            parameters: [
                ActionParameterSpec(key: "text", label: "Text to Copy", placeholder: "Enter text or {{output}}", defaultValue: "", isRequired: true)
            ]
        ),
        ActionDefinition(
            kind: .saveTextFile,
            title: String(localized: "Save Text File"),
            summary: String(localized: "Writes or appends text into a file in the shared app container."),
            category: .files,
            systemImage: "doc.badge.plus",
            backgroundSupport: .supported,
            isDestructive: false,
            limitationNote: String(localized: "Writes only to the app's own App Group sandbox."),
            parameters: [
                ActionParameterSpec(key: "filename", label: "Filename", placeholder: "log.txt", defaultValue: "log.txt", isRequired: true),
                ActionParameterSpec(key: "content", label: "Content", placeholder: "Entry text or {{output}}", defaultValue: "", isRequired: true)
            ]
        ),
        ActionDefinition(
            kind: .mediaPlayPause,
            title: String(localized: "Play / Pause Media"),
            summary: String(localized: "Toggles Apple Music system playback."),
            category: .media,
            systemImage: "playpause.fill",
            backgroundSupport: .conditional,
            isDestructive: false,
            limitationNote: String(localized: "Applies only to supported Apple Music playback sessions."),
            parameters: []
        ),
        ActionDefinition(
            kind: .httpRequest,
            title: String(localized: "HTTP Request"),
            summary: String(localized: "Sends a short GET or POST request to an HTTPS endpoint."),
            category: .network,
            systemImage: "network",
            backgroundSupport: .supported,
            isDestructive: false,
            limitationNote: String(localized: "Subject to Control Center extension timeout limits (8s timeout)."),
            parameters: [
                ActionParameterSpec(key: "url", label: "HTTPS URL", placeholder: "https://api.example.com/hook", defaultValue: "", isRequired: true),
                ActionParameterSpec(key: "method", label: "Method", placeholder: "GET or POST", defaultValue: "GET", isRequired: true),
                ActionParameterSpec(key: "body", label: "JSON Body (optional)", placeholder: "{\"event\":\"tap\"}", defaultValue: "", isRequired: false)
            ]
        ),
        ActionDefinition(
            kind: .randomNumber,
            title: String(localized: "Random Number"),
            summary: String(localized: "Generates an integer between a minimum and maximum bound."),
            category: .utilities,
            systemImage: "dice.fill",
            backgroundSupport: .supported,
            isDestructive: false,
            limitationNote: nil,
            parameters: [
                ActionParameterSpec(key: "min", label: "Minimum", placeholder: "1", defaultValue: "1", isRequired: true),
                ActionParameterSpec(key: "max", label: "Maximum", placeholder: "100", defaultValue: "100", isRequired: true)
            ]
        ),
        ActionDefinition(
            kind: .calculateExpression,
            title: String(localized: "Calculate"),
            summary: String(localized: "Evaluates a safe arithmetic expression (+, -, *, /, parentheses)."),
            category: .utilities,
            systemImage: "plus.forwardslash.minus",
            backgroundSupport: .supported,
            isDestructive: false,
            limitationNote: nil,
            parameters: [
                ActionParameterSpec(key: "expression", label: "Expression", placeholder: "(12 + 8) * 4", defaultValue: "12 * 4", isRequired: true)
            ]
        ),
        ActionDefinition(
            kind: .localNotification,
            title: String(localized: "Send Notification"),
            summary: String(localized: "Posts a local notification if notification permission is granted."),
            category: .automation,
            systemImage: "bell.badge",
            backgroundSupport: .supported,
            isDestructive: false,
            limitationNote: String(localized: "Requires user notification authorization."),
            parameters: [
                ActionParameterSpec(key: "title", label: "Title", placeholder: "Control Completed", defaultValue: "Control Completed", isRequired: true),
                ActionParameterSpec(key: "body", label: "Body", placeholder: "Output: {{output}}", defaultValue: "Action ran successfully.", isRequired: false)
            ]
        ),
        ActionDefinition(
            kind: .openURLScheme,
            title: String(localized: "Validate URL"),
            summary: String(localized: "Validates and stores a target URL for manual launch inside the app."),
            category: .automation,
            systemImage: "link",
            backgroundSupport: .foregroundOnly,
            isDestructive: false,
            limitationNote: String(localized: "Opening another app directly requires an OpenIntent or user tap in the main app."),
            parameters: [
                ActionParameterSpec(key: "url", label: "Target URL", placeholder: "https://example.com", defaultValue: "", isRequired: true)
            ]
        )
    ]

    static func definition(for kind: ActionKind) -> ActionDefinition {
        all.first(where: { $0.kind == kind }) ?? all[0]
    }

    static func groupedByCategory() -> [(ActionCategory, [ActionDefinition])] {
        ActionCategory.allCases.compactMap { category in
            let items = all.filter { $0.category == category }
            return items.isEmpty ? nil : (category, items)
        }
    }
}
