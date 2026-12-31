import Foundation

enum ActionRegistry {
    static let all: [ActionDefinition] = [
        make(.hapticPulse, "Haptic Feedback", "Triggers a short confirmation haptic when the system permits it.", .device, "iphone.radiowaves.left.and.right", support: .conditional, limitation: "Haptics may be suppressed while locked or in extension contexts."),
        make(.startTimer, "Start Timer", "Starts an app-owned countdown and schedules its completion notification.", .productivity, "timer", support: .conditional, limitation: "Requires notification authorization. Uses Controls' timer, not Apple's Clock timer.", parameters: [
            p("minutes", "Duration (minutes)", "25", "25"),
            p("label", "Label", "Focus", "Focus", required: false)
        ]),
        make(.stopTimer, "Stop Timer", "Stops the active Controls countdown.", .productivity, "stop.circle"),
        make(.copyText, "Copy Text", "Copies configured text. Use {{output}} to reuse the previous step's result.", .clipboard, "doc.on.clipboard", support: .conditional, limitation: "iOS may restrict clipboard writes in locked or background contexts.", parameters: [
            p("text", "Text to Copy", "Text or {{output}}", "")
        ]),
        make(.saveTextFile, "Save Text File", "Appends a timestamped entry to a text file in Controls storage.", .files, "doc.badge.plus", limitation: "Files are stored in the app's shared App Group container.", parameters: [
            p("filename", "Filename", "log.txt", "log.txt"),
            p("content", "Content", "Entry or {{output}}", "")
        ]),
        make(.mediaPlayPause, "Play / Pause Media", "Sends a play or pause command to the system music player.", .media, "playpause.fill", support: .conditional, limitation: "Playback behavior depends on an active compatible media session."),
        make(.httpRequest, "HTTP Request", "Sends an HTTPS request and returns its status code for later steps.", .network, "network", limitation: "Control Center execution must remain short; requests time out quickly.", parameters: [
            p("url", "HTTPS URL", "https://api.example.com/hook", ""),
            p("method", "Method", "GET, POST, PUT, PATCH, DELETE", "GET"),
            p("body", "JSON Body", "{\"event\":\"tap\"}", "", required: false)
        ]),
        make(.randomNumber, "Random Number", "Generates an integer between the configured bounds.", .utilities, "dice.fill", parameters: [
            p("min", "Minimum", "1", "1"),
            p("max", "Maximum", "100", "100")
        ]),
        make(.calculateExpression, "Calculate", "Evaluates a safe arithmetic expression.", .utilities, "plus.forwardslash.minus", parameters: [
            p("expression", "Expression", "(12 + 8) * 4", "12 * 4")
        ]),
        make(.localNotification, "Send Notification", "Schedules a local notification when notification permission is available.", .automation, "bell.badge.fill", support: .conditional, limitation: "Requires notification authorization.", parameters: [
            p("title", "Title", "Control Completed", "Control Completed"),
            p("body", "Body", "Output: {{output}}", "Action ran successfully.", required: false)
        ]),
        make(.openURLScheme, "Validate URL", "Validates a URL and passes it to the next step without opening another app.", .automation, "link", parameters: [
            p("url", "Target URL", "https://example.com", "")
        ]),

        // Clipboard
        make(.readClipboard, "Read Clipboard", "Reads available plain text from the clipboard and passes it to the next step.", .clipboard, "clipboard", support: .conditional, limitation: "Clipboard reads may be gated by iOS privacy behavior.", parameters: []),

        // Text transforms
        make(.uppercase, "Make UPPERCASE", "Converts text to uppercase.", .text, "textformat"),
        make(.lowercase, "Make lowercase", "Converts text to lowercase.", .text, "textformat"),
        make(.titleCase, "Make Title Case", "Capitalizes words in the supplied text.", .text, "textformat.abc"),
        make(.trimWhitespace, "Trim Extra Spaces", "Trims edges and collapses repeated whitespace.", .text, "text.alignleft"),
        make(.removeLineBreaks, "Remove Line Breaks", "Combines multiple lines into one paragraph.", .text, "text.alignleft"),
        make(.sortLines, "Sort Lines A–Z", "Sorts lines alphabetically while retaining their text.", .text, "list.bullet"),
        make(.removeDuplicateLines, "Remove Duplicate Lines", "Removes duplicate lines while preserving first occurrence order.", .text, "line.3.horizontal.decrease"),
        make(.reverseLines, "Reverse Lines", "Reverses the order of lines.", .text, "arrow.up.arrow.down"),
        make(.wordCount, "Word Count", "Counts words in the input text.", .text, "textformat"),
        make(.characterCount, "Character Count", "Counts characters in the input text.", .text, "number"),
        make(.findReplace, "Find & Replace", "Replaces every matching phrase with a replacement value.", .text, "magnifyingglass", parameters: [
            p("text", "Input Text", "Text or {{output}}", "{{output}}"),
            p("find", "Find", "Text to find", ""),
            p("replace", "Replace With", "Replacement", "", required: false)
        ]),
        make(.urlEncode, "URL Encode Text", "Percent-encodes text for safe use in a URL component.", .text, "link"),
        make(.urlDecode, "URL Decode Text", "Decodes percent-encoded text.", .text, "link"),
        make(.base64Encode, "Base64 Encode", "Encodes UTF-8 text as Base64.", .text, "function"),
        make(.base64Decode, "Base64 Decode", "Decodes Base64 text as UTF-8.", .text, "function"),
        make(.formatJSON, "Format JSON", "Pretty-prints a valid JSON value.", .text, "curlybraces"),
        make(.minifyJSON, "Minify JSON", "Serializes valid JSON without formatting whitespace.", .text, "curlybraces"),
        make(.slugify, "Slugify Text", "Creates a lowercase URL-friendly slug.", .text, "link"),
        make(.extractEmails, "Extract Email Addresses", "Finds unique email addresses in the supplied text.", .text, "envelope", parameters: [
            p("text", "Input Text", "Text or {{output}}", "{{output}}")
        ]),
        make(.extractURLs, "Extract URLs", "Finds web links in the supplied text.", .text, "link", parameters: [
            p("text", "Input Text", "Text or {{output}}", "{{output}}")
        ]),
        make(.cleanTrackingParameters, "Clean Tracking Parameters", "Removes common marketing and click-tracking query parameters from a URL.", .text, "link", parameters: [
            p("text", "URL", "URL or {{output}}", "{{output}}")
        ]),
        make(.addLineNumbers, "Add Line Numbers", "Prefixes each input line with its sequence number.", .text, "list.bullet", parameters: [
            p("text", "Input Text", "Text or {{output}}", "{{output}}")
        ]),
        make(.markdownBullets, "Wrap as Bullet List", "Formats each line as a Markdown bullet.", .text, "list.bullet", parameters: [
            p("text", "Input Text", "Text or {{output}}", "{{output}}")
        ]),
        make(.markdownQuote, "Wrap as Quote", "Formats each line as a Markdown block quote.", .text, "textformat", parameters: [
            p("text", "Input Text", "Text or {{output}}", "{{output}}")
        ]),

        // Date and identifiers
        make(.copyCurrentDate, "Copy Current Date", "Copies today's date in ISO yyyy-MM-dd format.", .time, "calendar", support: .conditional, limitation: "Clipboard writes may be restricted while Controls runs in the background."),
        make(.copyCurrentTime, "Copy Current Time", "Copies the current local time in 24-hour format.", .time, "clock.fill", support: .conditional, limitation: "Clipboard writes may be restricted while Controls runs in the background."),
        make(.copyTimestamp, "Copy Date & Time Stamp", "Copies the current ISO-8601 timestamp.", .time, "calendar", support: .conditional, limitation: "Clipboard writes may be restricted while Controls runs in the background."),
        make(.generateUUID, "Generate UUID", "Generates a random UUID and makes it available to later steps.", .utilities, "number"),
        make(.daysUntilDate, "Days Until Date", "Calculates whole calendar days from today to a yyyy-MM-dd date.", .time, "calendar", parameters: [
            p("date", "Target Date", "2027-01-01", "")
        ]),

        // App-owned data and state
        make(.appendScratchpad, "Append to Scratchpad", "Adds text to your shared Controls scratchpad.", .productivity, "note.text", parameters: [
            p("text", "Text to Append", "Text or {{output}}", "")
        ]),
        make(.readScratchpad, "Read Scratchpad", "Returns the current shared scratchpad text.", .productivity, "doc.text"),
        make(.clearScratchpad, "Clear Scratchpad", "Clears the shared Controls scratchpad.", .productivity, "trash", destructive: true),
        make(.readTextFile, "Read Text File", "Reads a text file from Controls' shared storage.", .files, "doc.text", parameters: [
            p("filename", "Filename", "log.txt", "log.txt")
        ]),
        make(.incrementCounter, "Increment Counter", "Adds a configurable amount to a named shared counter.", .logic, "plus.circle", parameters: [
            p("name", "Counter Name", "Steps", "Counter"),
            p("amount", "Increment By", "1", "1")
        ]),
        make(.setVariable, "Set Variable", "Stores a value in a named slot shared by Controls actions.", .logic, "function", parameters: [
            p("name", "Variable Name", "status", "value"),
            p("value", "Value", "Value or {{output}}", "")
        ]),
        make(.getVariable, "Get Variable", "Returns a saved shared variable for the next action.", .logic, "doc.text", parameters: [
            p("name", "Variable Name", "status", "value")
        ]),
        make(.toggleBooleanFlag, "Toggle Boolean Flag", "Flips a named true/false flag in shared Controls storage.", .logic, "switch.2", parameters: [
            p("name", "Flag Name", "At Desk", "At Desk")
        ]),

        // Calculations
        make(.percentage, "Percentage Of", "Calculates a percentage of a base number.", .utilities, "percent", parameters: [
            p("number", "Base Number", "200", "100"),
            p("percent", "Percentage", "15", "15")
        ]),
        make(.roundNumber, "Round Number", "Rounds a number to a chosen number of decimal places.", .utilities, "number", parameters: [
            p("number", "Number", "12.345", "{{output}}"),
            p("places", "Decimal Places (0–6)", "2", "2")
        ]),
        make(.convertDistance, "Convert km ↔ mi", "Converts kilometers to miles or miles to kilometers.", .utilities, "arrow.left.arrow.right", parameters: [
            p("value", "Distance", "10", "1"),
            p("direction", "Direction (kmToMi or miToKm)", "kmToMi", "kmToMi")
        ]),
        make(.convertTemperature, "Convert °C ↔ °F", "Converts Celsius to Fahrenheit or Fahrenheit to Celsius.", .utilities, "thermometer", parameters: [
            p("value", "Temperature", "20", "0"),
            p("direction", "Direction (cToF or fToC)", "cToF", "cToF")
        ]),
        make(.coinFlip, "Flip a Coin", "Returns Heads or Tails.", .utilities, "circle.lefthalf.filled"),
        make(.rollDice, "Roll Dice", "Rolls one or more standard six-sided dice.", .utilities, "die.face.5", parameters: [
            p("count", "Number of Dice (1–6)", "2", "1")
        ]),
        make(.sha256Hash, "Compute SHA-256 Hash", "Creates a SHA-256 digest from UTF-8 input text.", .utilities, "number", parameters: [
            p("text", "Input Text", "Text or {{output}}", "{{output}}")
        ]),
        make(.triggerShortcutProfile, "Run Shortcut Profile", "Triggers a saved Apple Shortcuts profile through its notification automation bridge.", .automation, "command", support: .conditional, limitation: "Requires an existing Controls Shortcut Profile, notification permission, and its matching personal automation.", parameters: [
            p("profileID", "Shortcut Profile ID", "Profile UUID", ""),
            p("mode", "Mode (start or stop)", "start", "start")
        ])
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

    private static func p(
        _ key: String,
        _ label: String,
        _ placeholder: String,
        _ defaultValue: String,
        required: Bool = true
    ) -> ActionParameterSpec {
        ActionParameterSpec(
            key: key,
            label: label,
            placeholder: placeholder,
            defaultValue: defaultValue,
            isRequired: required
        )
    }

    private static func make(
        _ kind: ActionKind,
        _ title: String,
        _ summary: String,
        _ category: ActionCategory,
        _ symbol: String,
        support: BackgroundSupport = .supported,
        limitation: String? = nil,
        destructive: Bool = false,
        parameters: [ActionParameterSpec] = []
    ) -> ActionDefinition {
        let outputDrivenKinds: Set<ActionKind> = [
            .uppercase, .lowercase, .titleCase, .trimWhitespace, .removeLineBreaks,
            .sortLines, .removeDuplicateLines, .reverseLines, .wordCount, .characterCount,
            .urlEncode, .urlDecode, .base64Encode, .base64Decode, .formatJSON, .minifyJSON, .slugify,
            .extractEmails, .extractURLs, .cleanTrackingParameters, .addLineNumbers, .markdownBullets, .markdownQuote, .sha256Hash
        ]
        let finalParameters = parameters.isEmpty && outputDrivenKinds.contains(kind)
            ? [p("text", "Input Text", "Text or {{output}}", "{{output}}")]
            : parameters
        return ActionDefinition(
            kind: kind,
            title: String(localized: String.LocalizationValue(title)),
            summary: String(localized: String.LocalizationValue(summary)),
            category: category,
            systemImage: symbol,
            backgroundSupport: support,
            isDestructive: destructive,
            limitationNote: limitation.map { String(localized: String.LocalizationValue($0)) },
            parameters: finalParameters
        )
    }
}
