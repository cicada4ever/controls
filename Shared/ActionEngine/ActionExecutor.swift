import Foundation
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
        guard method == "GET" || method == "POST" else {
            return ActionExecutionResult(succeeded: false, summary: "HTTP method must be GET or POST", outputValue: nil)
        }

        var request = URLRequest(url: url, timeoutInterval: 8)
        request.httpMethod = method
        request.setValue("application/json", forHTTPHeaderField: "Accept")

        if method == "POST", let body = parameters["body"], !body.isEmpty {
            let bodyData = Data(body.utf8)
            do {
                _ = try JSONSerialization.jsonObject(with: bodyData, options: [.fragmentsAllowed])
            } catch {
                return ActionExecutionResult(succeeded: false, summary: "POST body must contain valid JSON", outputValue: nil)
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
            let formatted = value.truncatingRemainder(dividingBy: 1) == 0 ? String(format: "%.0f", value) : String(format: "%g", value)
            return ActionExecutionResult(succeeded: true, summary: "= \(formatted)", outputValue: formatted)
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
