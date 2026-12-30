import Foundation
import CryptoKit
@preconcurrency import UserNotifications
#if canImport(UIKit)
import UIKit
#endif
#if canImport(MediaPlayer)
import MediaPlayer
#endif

actor ActionExecutor {
    static let shared = ActionExecutor()

    private let activeTimerKey = "activeTimerEndDate"
    private let activeTimerNotificationID = "com.cicada.Controls.T3DV5MD4YZ.timer"

    func executeSequence(
        _ actions: [ConfiguredAction],
        targetState: Bool?
    ) async -> ActionExecutionResult {
        var lastOutput: String?
        var completedCount = 0

        for action in actions {
            if let required = action.runOnlyWhenStateMatches, let targetState, required != targetState {
                continue
            }
            if let expectedOutput = action.runOnlyWhenOutputEquals,
               lastOutput != expectedOutput {
                continue
            }

            let resolved = substitutingPreviousOutput(in: action, previousOutput: lastOutput)
            let result = await executeSingle(resolved)
            if !result.succeeded {
                return ActionExecutionResult(
                    succeeded: false,
                    summary: "Step \(completedCount + 1) failed: \(result.summary)",
                    outputValue: result.outputValue
                )
            }
            lastOutput = result.outputValue
            completedCount += 1
        }

        if completedCount == 0 {
            return ActionExecutionResult(succeeded: true, summary: "No matching actions", outputValue: nil)
        }
        return ActionExecutionResult(
            succeeded: true,
            summary: lastOutput ?? "Completed \(completedCount) action(s)",
            outputValue: lastOutput
        )
    }

    private func substitutingPreviousOutput(in action: ConfiguredAction, previousOutput: String?) -> ConfiguredAction {
        guard let previousOutput else { return action }
        var copy = action
        copy.parameters = action.parameters.mapValues { $0.replacingOccurrences(of: "{{output}}", with: previousOutput) }
        return copy
    }

    private func executeSingle(_ action: ConfiguredAction) async -> ActionExecutionResult {
        switch action.kind {
        case .hapticPulse:
            return await triggerHaptic()
        case .startTimer:
            return await startTimer(parameters: action.parameters)
        case .stopTimer:
            return stopTimer()
        case .copyText:
            return await copyText(parameters: action.parameters)
        case .saveTextFile:
            return saveTextFile(parameters: action.parameters)
        case .mediaPlayPause:
            return await toggleMediaPlayback()
        case .httpRequest:
            return await sendHTTPRequest(parameters: action.parameters)
        case .randomNumber:
            return generateRandomNumber(parameters: action.parameters)
        case .calculateExpression:
            return evaluateExpression(parameters: action.parameters)
        case .localNotification:
            return await postNotification(parameters: action.parameters)
        case .openURLScheme:
            return validateURL(parameters: action.parameters)
        default:
            return await executeAdditional(action)
        }
    }

    private func triggerHaptic() async -> ActionExecutionResult {
        #if canImport(UIKit)
        await MainActor.run {
            let generator = UIImpactFeedbackGenerator(style: .medium)
            generator.prepare()
            generator.impactOccurred()
        }
        return ActionExecutionResult(succeeded: true, summary: "Haptic triggered", outputValue: nil)
        #else
        return ActionExecutionResult(succeeded: false, summary: "Haptics unavailable", outputValue: nil)
        #endif
    }

    private func startTimer(parameters: [String: String]) async -> ActionExecutionResult {
        guard let minutes = Double(parameters["minutes"] ?? "25"),
              minutes.isFinite, minutes > 0, minutes <= 1440 else {
            return ActionExecutionResult(succeeded: false, summary: "Enter a timer duration from 0 to 1440 minutes", outputValue: nil)
        }
        guard let defaults = UserDefaults(suiteName: AppConstants.appGroupIdentifier) else {
            return ActionExecutionResult(succeeded: false, summary: "Shared app storage is unavailable", outputValue: nil)
        }

        let center = UNUserNotificationCenter.current()
        let settings = await center.notificationSettings()
        guard settings.authorizationStatus == .authorized ||
                settings.authorizationStatus == .provisional ||
                settings.authorizationStatus == .ephemeral else {
            return ActionExecutionResult(succeeded: false, summary: "Enable notifications before starting a timer", outputValue: nil)
        }

        let label = parameters["label"].flatMap { $0.isEmpty ? nil : $0 } ?? "Focus Timer"
        let duration = minutes * 60
        let endDate = Date().addingTimeInterval(duration)
        let content = UNMutableNotificationContent()
        content.title = label
        content.body = "Your timer has finished."
        content.sound = .default
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: duration, repeats: false)
        let request = UNNotificationRequest(
            identifier: activeTimerNotificationID,
            content: content,
            trigger: trigger
        )

        do {
            try await center.add(request)
            defaults.set(endDate, forKey: activeTimerKey)
            let durationLabel = minutes.rounded() == minutes ? "\(Int(minutes))m" : "\(minutes)m"
            return ActionExecutionResult(
                succeeded: true,
                summary: "Timer started: \(durationLabel)",
                outputValue: durationLabel
            )
        } catch {
            defaults.removeObject(forKey: activeTimerKey)
            return ActionExecutionResult(
                succeeded: false,
                summary: "Could not schedule timer: \(error.localizedDescription)",
                outputValue: nil
            )
        }
    }

    private func stopTimer() -> ActionExecutionResult {
        guard let defaults = UserDefaults(suiteName: AppConstants.appGroupIdentifier) else {
            return ActionExecutionResult(succeeded: false, summary: "Shared app storage is unavailable", outputValue: nil)
        }
        defaults.removeObject(forKey: activeTimerKey)
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [activeTimerNotificationID])
        return ActionExecutionResult(succeeded: true, summary: "Timer stopped", outputValue: "Stopped")
    }

    private func copyText(parameters: [String: String]) async -> ActionExecutionResult {
        let text = parameters["text"] ?? ""
        guard !text.isEmpty else {
            return ActionExecutionResult(succeeded: false, summary: "Text is empty", outputValue: nil)
        }
        #if canImport(UIKit)
        await MainActor.run {
            UIPasteboard.general.string = text
        }
        return ActionExecutionResult(succeeded: true, summary: "Copied", outputValue: text)
        #else
        return ActionExecutionResult(succeeded: false, summary: "Clipboard unavailable", outputValue: nil)
        #endif
    }

    private func saveTextFile(parameters: [String: String]) -> ActionExecutionResult {
        guard let dir = AppConstants.sharedFilesDirectory else {
            return ActionExecutionResult(succeeded: false, summary: "App Group unavailable", outputValue: nil)
        }
        let rawName = (parameters["filename"] ?? "log.txt").trimmingCharacters(in: .whitespacesAndNewlines)
        let safeName = URL(fileURLWithPath: rawName).lastPathComponent
        guard !safeName.isEmpty else {
            return ActionExecutionResult(succeeded: false, summary: "Invalid filename", outputValue: nil)
        }
        let fileURL = dir.appendingPathComponent(safeName)
        let line = "\(ISO8601DateFormatter().string(from: .now)) — \(parameters["content"] ?? "")\n"
        guard let data = line.data(using: .utf8) else {
            return ActionExecutionResult(succeeded: false, summary: "Encoding failed", outputValue: nil)
        }
        do {
            if FileManager.default.fileExists(atPath: fileURL.path) {
                let handle = try FileHandle(forWritingTo: fileURL)
                try handle.seekToEnd()
                try handle.write(contentsOf: data)
                try handle.close()
            } else {
                try data.write(to: fileURL, options: .atomic)
            }
            return ActionExecutionResult(succeeded: true, summary: "Saved \(safeName)", outputValue: safeName)
        } catch {
            return ActionExecutionResult(succeeded: false, summary: error.localizedDescription, outputValue: nil)
        }
    }

    private func toggleMediaPlayback() async -> ActionExecutionResult {
        #if canImport(MediaPlayer)
        let command = await MainActor.run { () -> String in
            let player = MPMusicPlayerController.systemMusicPlayer
            if player.playbackState == .playing {
                player.pause()
                return "Pause"
            } else {
                player.play()
                return "Play"
            }
        }
        return ActionExecutionResult(
            succeeded: true,
            summary: "\(command) command sent; playback depends on an active supported Music session",
            outputValue: command
        )
        #else
        return ActionExecutionResult(succeeded: false, summary: "Media unavailable", outputValue: nil)
        #endif
    }

    private func sendHTTPRequest(parameters: [String: String]) async -> ActionExecutionResult {
        guard let rawURL = parameters["url"],
              let url = URL(string: rawURL),
              url.scheme?.lowercased() == "https",
              let host = url.host, !host.isEmpty,
              url.user == nil, url.password == nil else {
            return ActionExecutionResult(succeeded: false, summary: "Valid HTTPS URL required", outputValue: nil)
        }

        let method = (parameters["method"] ?? "GET")
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .uppercased()
        guard ["GET", "POST", "PUT", "PATCH", "DELETE"].contains(method) else {
            return ActionExecutionResult(succeeded: false, summary: "Unsupported HTTP method", outputValue: nil)
        }

        var request = URLRequest(url: url, timeoutInterval: 8)
        request.httpMethod = method
        request.setValue("application/json", forHTTPHeaderField: "Accept")

        if method != "GET", let body = parameters["body"], !body.isEmpty {
            let bodyData = Data(body.utf8)
            do {
                _ = try JSONSerialization.jsonObject(with: bodyData, options: [.fragmentsAllowed])
            } catch {
                return ActionExecutionResult(succeeded: false, summary: "Request body must contain valid JSON", outputValue: nil)
            }
            request.httpBody = bodyData
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        }

        do {
            let (_, response) = try await URLSession.shared.data(for: request)
            guard let httpResponse = response as? HTTPURLResponse else {
                return ActionExecutionResult(succeeded: false, summary: "Server returned an invalid HTTP response", outputValue: nil)
            }
            guard httpResponse.url?.scheme?.lowercased() == "https" else {
                return ActionExecutionResult(succeeded: false, summary: "HTTPS redirects are required", outputValue: nil)
            }

            let code = httpResponse.statusCode
            let succeeded = (200...299).contains(code)
            return ActionExecutionResult(
                succeeded: succeeded,
                summary: "HTTP \(code)",
                outputValue: "\(code)"
            )
        } catch {
            return ActionExecutionResult(succeeded: false, summary: error.localizedDescription, outputValue: nil)
        }
    }

    func generateRandomNumber(parameters: [String: String]) -> ActionExecutionResult {
        let minVal = Int(parameters["min"] ?? "1") ?? 1
        let maxVal = Int(parameters["max"] ?? "100") ?? 100
        guard minVal <= maxVal else {
            return ActionExecutionResult(succeeded: false, summary: "Min must be <= Max", outputValue: nil)
        }
        let value = Int.random(in: minVal...maxVal)
        return ActionExecutionResult(succeeded: true, summary: "Result: \(value)", outputValue: "\(value)")
    }

    func evaluateExpression(parameters: [String: String]) -> ActionExecutionResult {
        let expr = (parameters["expression"] ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        do {
            let value = try ArithmeticParser.evaluate(expr)
            return numberResult(value, summary: "Calculated")
        } catch {
            return ActionExecutionResult(succeeded: false, summary: error.localizedDescription, outputValue: nil)
        }
    }

    private func postNotification(parameters: [String: String]) async -> ActionExecutionResult {
        let center = UNUserNotificationCenter.current()
        let settings = await center.notificationSettings()
        guard settings.authorizationStatus == .authorized || settings.authorizationStatus == .provisional else {
            return ActionExecutionResult(succeeded: false, summary: "Notification permission required", outputValue: nil)
        }
        let content = UNMutableNotificationContent()
        content.title = parameters["title"].flatMap { $0.isEmpty ? nil : $0 } ?? "Control"
        content.body = parameters["body"] ?? ""
        content.sound = .default
        let request = UNNotificationRequest(
            identifier: UUID().uuidString,
            content: content,
            trigger: UNTimeIntervalNotificationTrigger(timeInterval: 1, repeats: false)
        )
        do {
            try await center.add(request)
            return ActionExecutionResult(succeeded: true, summary: "Notification sent", outputValue: nil)
        } catch {
            return ActionExecutionResult(succeeded: false, summary: error.localizedDescription, outputValue: nil)
        }
    }

    private func validateURL(parameters: [String: String]) -> ActionExecutionResult {
        guard let raw = parameters["url"], let url = URL(string: raw), url.scheme != nil else {
            return ActionExecutionResult(succeeded: false, summary: "Invalid URL", outputValue: nil)
        }
        return ActionExecutionResult(succeeded: true, summary: "Ready: \(url.host ?? url.absoluteString)", outputValue: url.absoluteString)
    }
}


private extension ActionExecutor {
    func executeAdditional(_ action: ConfiguredAction) async -> ActionExecutionResult {
        let parameters = action.parameters
        let input = parameters["text"] ?? ""

        switch action.kind {
        case .readClipboard:
            #if canImport(UIKit)
            let value = await MainActor.run { UIPasteboard.general.string ?? "" }
            guard !value.isEmpty else {
                return ActionExecutionResult(succeeded: false, summary: "No readable text on clipboard", outputValue: nil)
            }
            return ActionExecutionResult(succeeded: true, summary: "Clipboard text loaded", outputValue: value)
            #else
            return ActionExecutionResult(succeeded: false, summary: "Clipboard unavailable", outputValue: nil)
            #endif

        case .uppercase:
            return textResult(input.uppercased(), label: "Uppercase text ready")
        case .lowercase:
            return textResult(input.lowercased(), label: "Lowercase text ready")
        case .titleCase:
            return textResult(input.capitalized, label: "Title Case text ready")
        case .trimWhitespace:
            let cleaned = input.split(whereSeparator: \.isWhitespace).joined(separator: " ")
            return textResult(cleaned, label: "Whitespace cleaned")
        case .removeLineBreaks:
            let cleaned = input
                .components(separatedBy: .newlines)
                .map { $0.trimmingCharacters(in: .whitespaces) }
                .filter { !$0.isEmpty }
                .joined(separator: " ")
            return textResult(cleaned, label: "Line breaks removed")
        case .sortLines:
            return textResult(input.components(separatedBy: .newlines).sorted { $0.localizedStandardCompare($1) == .orderedAscending }.joined(separator: "\n"), label: "Lines sorted")
        case .removeDuplicateLines:
            var seen = Set<String>()
            let lines = input.components(separatedBy: .newlines).filter { seen.insert($0).inserted }
            return textResult(lines.joined(separator: "\n"), label: "Duplicate lines removed")
        case .reverseLines:
            return textResult(input.components(separatedBy: .newlines).reversed().joined(separator: "\n"), label: "Lines reversed")
        case .wordCount:
            let count = input.split(whereSeparator: \.isWhitespace).count
            return ActionExecutionResult(succeeded: true, summary: "Word count: \(count)", outputValue: String(count))
        case .characterCount:
            let count = input.count
            return ActionExecutionResult(succeeded: true, summary: "Character count: \(count)", outputValue: String(count))
        case .findReplace:
            let needle = parameters["find"] ?? ""
            guard !needle.isEmpty else {
                return ActionExecutionResult(succeeded: false, summary: "Enter text to find", outputValue: nil)
            }
            let replacement = input.replacingOccurrences(of: needle, with: parameters["replace"] ?? "")
            return textResult(replacement, label: "Text replaced")
        case .urlEncode:
            let unreservedCharacters = CharacterSet(charactersIn: "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-._~")
            guard let encoded = input.addingPercentEncoding(withAllowedCharacters: unreservedCharacters) else {
                return ActionExecutionResult(succeeded: false, summary: "Could not encode text", outputValue: nil)
            }
            return textResult(encoded, label: "URL-encoded text ready")
        case .urlDecode:
            guard let decoded = input.removingPercentEncoding else {
                return ActionExecutionResult(succeeded: false, summary: "Invalid percent-encoded text", outputValue: nil)
            }
            return textResult(decoded, label: "Decoded text ready")
        case .base64Encode:
            return textResult(Data(input.utf8).base64EncodedString(), label: "Base64 text ready")
        case .base64Decode:
            guard let data = Data(base64Encoded: input), let decoded = String(data: data, encoding: .utf8) else {
                return ActionExecutionResult(succeeded: false, summary: "Input is not valid UTF-8 Base64", outputValue: nil)
            }
            return textResult(decoded, label: "Base64 decoded")
        case .formatJSON:
            return jsonResult(input, pretty: true)
        case .minifyJSON:
            return jsonResult(input, pretty: false)
        case .slugify:
            let folded = input.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: .current)
            let words = folded.components(separatedBy: CharacterSet.alphanumerics.inverted).filter { !$0.isEmpty }
            return textResult(words.joined(separator: "-"), label: "Slug created")
        case .extractEmails:
            let pattern = #"[A-Z0-9._%+-]+@[A-Z0-9.-]+\.[A-Z]{2,}"#
            guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]) else {
                return ActionExecutionResult(succeeded: false, summary: "Could not prepare email matcher", outputValue: nil)
            }
            let range = NSRange(input.startIndex..., in: input)
            var seen = Set<String>()
            let values = regex.matches(in: input, range: range).compactMap { match -> String? in
                guard let range = Range(match.range, in: input) else { return nil }
                let email = String(input[range])
                return seen.insert(email.lowercased()).inserted ? email : nil
            }
            return textResult(values.joined(separator: "\n"), label: "Extracted \(values.count) email address(es)")
        case .extractURLs:
            let pattern = #"https?://[^\s<>()]+"#
            guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]) else {
                return ActionExecutionResult(succeeded: false, summary: "Could not prepare URL matcher", outputValue: nil)
            }
            let range = NSRange(input.startIndex..., in: input)
            var seen = Set<String>()
            let values = regex.matches(in: input, range: range).compactMap { match -> String? in
                guard let range = Range(match.range, in: input) else { return nil }
                let url = String(input[range]).trimmingCharacters(in: CharacterSet(charactersIn: ".,;!?)\"'"))
                return seen.insert(url).inserted ? url : nil
            }
            return textResult(values.joined(separator: "\n"), label: "Extracted \(values.count) URL(s)")
        case .cleanTrackingParameters:
            guard let url = URL(string: input),
                  var components = URLComponents(url: url, resolvingAgainstBaseURL: false),
                  let scheme = components.scheme?.lowercased(),
                  ["http", "https"].contains(scheme),
                  components.host != nil else {
                return ActionExecutionResult(succeeded: false, summary: "Enter one valid HTTP or HTTPS URL", outputValue: nil)
            }
            let trackingNames: Set<String> = ["fbclid", "gclid", "mc_cid", "mc_eid", "igshid", "si"]
            components.queryItems = components.queryItems?.filter { item in
                let name = item.name.lowercased()
                return !name.hasPrefix("utm_") && !trackingNames.contains(name)
            }
            if components.queryItems?.isEmpty == true {
                components.queryItems = nil
            }
            guard let cleanedURL = components.url?.absoluteString else {
                return ActionExecutionResult(succeeded: false, summary: "Could not clean URL", outputValue: nil)
            }
            return textResult(cleanedURL, label: "Tracking parameters removed")
        case .addLineNumbers:
            let lines = input.components(separatedBy: .newlines)
            let numbered = lines.enumerated().map { index, line in "\(index + 1). \(line)" }
            return textResult(numbered.joined(separator: "\n"), label: "Line numbers added")
        case .markdownBullets:
            let lines = input.components(separatedBy: .newlines)
            return textResult(lines.map { $0.isEmpty ? "" : "- \($0)" }.joined(separator: "\n"), label: "Markdown bullets added")
        case .markdownQuote:
            let lines = input.components(separatedBy: .newlines)
            return textResult(lines.map { $0.isEmpty ? ">" : "> \($0)" }.joined(separator: "\n"), label: "Markdown quote added")

        case .copyCurrentDate:
            let components = Calendar.current.dateComponents([.year, .month, .day], from: .now)
            guard let year = components.year, let month = components.month, let day = components.day else {
                return ActionExecutionResult(succeeded: false, summary: "Could not read the current date", outputValue: nil)
            }
            func twoDigits(_ value: Int) -> String { value < 10 ? "0\(value)" : String(value) }
            let date = "\(year)-\(twoDigits(month))-\(twoDigits(day))"
            return await writeClipboard(date, summary: "Current date copied")
        case .copyCurrentTime:
            let time = Date.now.formatted(Date.FormatStyle().hour(.twoDigits(amPM: .omitted)).minute(.twoDigits))
            return await writeClipboard(time, summary: "Current time copied")
        case .copyTimestamp:
            return await writeClipboard(ISO8601DateFormatter().string(from: .now), summary: "Timestamp copied")
        case .generateUUID:
            let value = UUID().uuidString.lowercased()
            return ActionExecutionResult(succeeded: true, summary: "UUID generated", outputValue: value)
        case .daysUntilDate:
            guard let raw = parameters["date"] else {
                return ActionExecutionResult(succeeded: false, summary: "Enter a date as yyyy-MM-dd", outputValue: nil)
            }
            let parts = raw.split(separator: "-", omittingEmptySubsequences: false)
            guard parts.count == 3,
                  let year = Int(parts[0]), let month = Int(parts[1]), let day = Int(parts[2]) else {
                return ActionExecutionResult(succeeded: false, summary: "Enter a valid date as yyyy-MM-dd", outputValue: nil)
            }
            let calendar = Calendar.current
            guard let target = calendar.date(from: DateComponents(year: year, month: month, day: day)) else {
                return ActionExecutionResult(succeeded: false, summary: "Enter a valid date as yyyy-MM-dd", outputValue: nil)
            }
            let normalized = calendar.dateComponents([.year, .month, .day], from: target)
            guard normalized.year == year, normalized.month == month, normalized.day == day else {
                return ActionExecutionResult(succeeded: false, summary: "Enter a valid date as yyyy-MM-dd", outputValue: nil)
            }
            let start = calendar.startOfDay(for: .now)
            let end = calendar.startOfDay(for: target)
            guard let days = calendar.dateComponents([.day], from: start, to: end).day else {
                return ActionExecutionResult(succeeded: false, summary: "Could not calculate date interval", outputValue: nil)
            }
            return ActionExecutionResult(succeeded: true, summary: "\(days) day(s) until target date", outputValue: String(days))

        case .appendScratchpad:
            guard let defaults = sharedDefaults() else { return storageUnavailable() }
            let existing = defaults.string(forKey: "scratchpad") ?? ""
            let addition = input.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !addition.isEmpty else {
                return ActionExecutionResult(succeeded: false, summary: "Scratchpad text is empty", outputValue: nil)
            }
            let updated = existing.isEmpty ? addition : existing + "\n" + addition
            defaults.set(updated, forKey: "scratchpad")
            return ActionExecutionResult(succeeded: true, summary: "Added to scratchpad", outputValue: updated)
        case .readScratchpad:
            guard let defaults = sharedDefaults() else { return storageUnavailable() }
            let value = defaults.string(forKey: "scratchpad") ?? ""
            guard !value.isEmpty else { return ActionExecutionResult(succeeded: false, summary: "Scratchpad is empty", outputValue: nil) }
            return ActionExecutionResult(succeeded: true, summary: "Scratchpad loaded", outputValue: value)
        case .clearScratchpad:
            guard let defaults = sharedDefaults() else { return storageUnavailable() }
            defaults.removeObject(forKey: "scratchpad")
            return ActionExecutionResult(succeeded: true, summary: "Scratchpad cleared", outputValue: "")
        case .readTextFile:
            guard let directory = AppConstants.sharedFilesDirectory else { return storageUnavailable() }
            let name = URL(fileURLWithPath: parameters["filename"] ?? "").lastPathComponent
            guard !name.isEmpty else { return ActionExecutionResult(succeeded: false, summary: "Enter a filename", outputValue: nil) }
            let fileURL = directory.appendingPathComponent(name)
            do {
                let value = try String(contentsOf: fileURL, encoding: .utf8)
                return ActionExecutionResult(succeeded: true, summary: "Read \(name)", outputValue: value)
            } catch {
                return ActionExecutionResult(succeeded: false, summary: "Could not read file: \(error.localizedDescription)", outputValue: nil)
            }
        case .incrementCounter:
            guard let defaults = sharedDefaults() else { return storageUnavailable() }
            guard let key = counterKey(parameters["name"]),
                  let amount = Double(parameters["amount"] ?? "1"), amount.isFinite else {
                return ActionExecutionResult(succeeded: false, summary: "Enter a valid counter name and increment", outputValue: nil)
            }
            let next = defaults.double(forKey: key) + amount
            defaults.set(next, forKey: key)
            return ActionExecutionResult(succeeded: true, summary: "Counter updated: \(next)", outputValue: String(next))
        case .setVariable:
            guard let defaults = sharedDefaults() else { return storageUnavailable() }
            guard let key = variableKey(parameters["name"]), let value = parameters["value"] else {
                return ActionExecutionResult(succeeded: false, summary: "Enter a variable name and value", outputValue: nil)
            }
            defaults.set(value, forKey: key)
            return ActionExecutionResult(succeeded: true, summary: "Variable saved", outputValue: value)
        case .getVariable:
            guard let defaults = sharedDefaults() else { return storageUnavailable() }
            guard let key = variableKey(parameters["name"]), let value = defaults.string(forKey: key) else {
                return ActionExecutionResult(succeeded: false, summary: "Variable was not found", outputValue: nil)
            }
            return ActionExecutionResult(succeeded: true, summary: "Variable loaded", outputValue: value)
        case .toggleBooleanFlag:
            guard let defaults = sharedDefaults() else { return storageUnavailable() }
            guard let key = flagKey(parameters["name"]) else {
                return ActionExecutionResult(succeeded: false, summary: "Enter a flag name", outputValue: nil)
            }
            let next = !defaults.bool(forKey: key)
            defaults.set(next, forKey: key)
            return ActionExecutionResult(succeeded: true, summary: "Flag is now \(next ? "On" : "Off")", outputValue: String(next))

        case .percentage:
            guard let number = Double(parameters["number"] ?? ""), let percent = Double(parameters["percent"] ?? ""),
                  number.isFinite, percent.isFinite else {
                return ActionExecutionResult(succeeded: false, summary: "Enter valid numbers", outputValue: nil)
            }
            let result = number * percent / 100
            return numberResult(result, summary: "\(percent)% of \(number)")
        case .roundNumber:
            guard let number = Double(parameters["number"] ?? ""), number.isFinite,
                  let places = Int(parameters["places"] ?? "2"), (0...6).contains(places) else {
                return ActionExecutionResult(succeeded: false, summary: "Enter a number and 0–6 decimal places", outputValue: nil)
            }
            let scale = pow(10.0, Double(places))
            let result = (number * scale).rounded() / scale
            return numberResult(result, summary: "Number rounded")
        case .convertDistance:
            guard let value = Double(parameters["value"] ?? ""), value.isFinite else {
                return ActionExecutionResult(succeeded: false, summary: "Enter a valid distance", outputValue: nil)
            }
            let direction = parameters["direction"] ?? "kmToMi"
            let result: Double
            let label: String
            switch direction {
            case "kmToMi": result = value * 0.621371; label = "miles"
            case "miToKm": result = value / 0.621371; label = "kilometers"
            default: return ActionExecutionResult(succeeded: false, summary: "Choose kmToMi or miToKm", outputValue: nil)
            }
            return numberResult(result, summary: "Converted to \(label)")
        case .convertTemperature:
            guard let value = Double(parameters["value"] ?? ""), value.isFinite else {
                return ActionExecutionResult(succeeded: false, summary: "Enter a valid temperature", outputValue: nil)
            }
            let direction = parameters["direction"] ?? "cToF"
            let result: Double
            let label: String
            switch direction {
            case "cToF": result = value * 9 / 5 + 32; label = "°F"
            case "fToC": result = (value - 32) * 5 / 9; label = "°C"
            default: return ActionExecutionResult(succeeded: false, summary: "Choose cToF or fToC", outputValue: nil)
            }
            return numberResult(result, summary: "Converted to \(label)")
        case .coinFlip:
            let result = Bool.random() ? "Heads" : "Tails"
            return ActionExecutionResult(succeeded: true, summary: result, outputValue: result)
        case .rollDice:
            guard let count = Int(parameters["count"] ?? "1"), (1...6).contains(count) else {
                return ActionExecutionResult(succeeded: false, summary: "Choose 1–6 dice", outputValue: nil)
            }
            let rolls = (0..<count).map { _ in Int.random(in: 1...6) }
            return ActionExecutionResult(succeeded: true, summary: "Rolled: \(rolls.map(String.init).joined(separator: ", "))", outputValue: rolls.map(String.init).joined(separator: ", "))

        case .sha256Hash:
            let digest = SHA256.hash(data: Data(input.utf8))
            let value = digest.map { String(format: "%02x", $0) }.joined()
            return ActionExecutionResult(succeeded: true, summary: "SHA-256 digest generated", outputValue: value)

        case .triggerShortcutProfile:
            guard let rawID = parameters["profileID"],
                  let profileID = UUID(uuidString: rawID),
                  ShortcutStateStore.shared.profile(id: profileID) != nil else {
                return ActionExecutionResult(succeeded: false, summary: "Select a valid saved Shortcut Profile UUID", outputValue: nil)
            }
            let mode = (parameters["mode"] ?? "start").lowercased()
            guard mode == "start" || mode == "stop" else {
                return ActionExecutionResult(succeeded: false, summary: "Shortcut mode must be start or stop", outputValue: nil)
            }
            let outcome = await ShortcutBridge.trigger(
                profileID: profileID,
                action: mode == "stop" ? .stop : .start
            )
            guard outcome.isSuccess else {
                return ActionExecutionResult(succeeded: false, summary: outcome.failureDetail, outputValue: nil)
            }
            return ActionExecutionResult(succeeded: true, summary: "Shortcut profile triggered", outputValue: profileID.uuidString)

        default:
            return ActionExecutionResult(succeeded: false, summary: "This action is not implemented", outputValue: nil)
        }
    }

    func textResult(_ value: String, label: String) -> ActionExecutionResult {
        ActionExecutionResult(succeeded: true, summary: label, outputValue: value)
    }

    func jsonResult(_ input: String, pretty: Bool) -> ActionExecutionResult {
        guard let data = input.data(using: .utf8) else {
            return ActionExecutionResult(succeeded: false, summary: "JSON input is empty", outputValue: nil)
        }
        do {
            let object = try JSONSerialization.jsonObject(with: data, options: [.fragmentsAllowed])
            let options: JSONSerialization.WritingOptions = pretty ? [.prettyPrinted, .sortedKeys, .fragmentsAllowed] : [.sortedKeys, .fragmentsAllowed]
            let encoded = try JSONSerialization.data(withJSONObject: object, options: options)
            guard let result = String(data: encoded, encoding: .utf8) else {
                return ActionExecutionResult(succeeded: false, summary: "Could not encode JSON", outputValue: nil)
            }
            return textResult(result, label: pretty ? "JSON formatted" : "JSON minified")
        } catch {
            return ActionExecutionResult(succeeded: false, summary: "Invalid JSON: \(error.localizedDescription)", outputValue: nil)
        }
    }

    func writeClipboard(_ value: String, summary: String) async -> ActionExecutionResult {
        #if canImport(UIKit)
        await MainActor.run { UIPasteboard.general.string = value }
        return ActionExecutionResult(succeeded: true, summary: summary, outputValue: value)
        #else
        return ActionExecutionResult(succeeded: false, summary: "Clipboard unavailable", outputValue: nil)
        #endif
    }

    func sharedDefaults() -> UserDefaults? {
        UserDefaults(suiteName: AppConstants.appGroupIdentifier)
    }

    func variableKey(_ name: String?) -> String? {
        namedStorageKey("variable", name: name)
    }

    func counterKey(_ name: String?) -> String? {
        namedStorageKey("counter", name: name)
    }

    func flagKey(_ name: String?) -> String? {
        namedStorageKey("flag", name: name)
    }

    func namedStorageKey(_ namespace: String, name: String?) -> String? {
        let cleaned = name?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        guard !cleaned.isEmpty, cleaned.count <= 64 else { return nil }
        return "control.\(namespace).\(cleaned)"
    }

    func storageUnavailable() -> ActionExecutionResult {
        ActionExecutionResult(succeeded: false, summary: "Shared app storage is unavailable", outputValue: nil)
    }

    func numberResult(_ value: Double, summary: String) -> ActionExecutionResult {
        guard value.isFinite else {
            return ActionExecutionResult(succeeded: false, summary: "Calculation result is not finite", outputValue: nil)
        }
        let output = value.formatted(.number.precision(.fractionLength(0...6)))
        return ActionExecutionResult(succeeded: true, summary: "\(summary): \(output)", outputValue: output)
    }
}