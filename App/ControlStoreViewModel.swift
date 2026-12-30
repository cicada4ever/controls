import Foundation
import Observation
import SwiftData
import WidgetKit

@Observable
@MainActor
final class ControlStoreViewModel {
    var searchText = ""
    var errorMessage: String?
    private(set) var runningControlIDs: Set<UUID> = []

    func isRunning(_ control: ControlConfig) -> Bool {
        runningControlIDs.contains(control.id)
    }

    func filteredControls(_ controls: [ControlConfig]) -> [ControlConfig] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return controls }
        return controls.filter {
            $0.name.localizedCaseInsensitiveContains(query)
                || $0.template.displayName.localizedCaseInsensitiveContains(query)
                || $0.collectionName.localizedCaseInsensitiveContains(query)
        }
    }

    func reloadControlCenter() {
        ControlCenter.shared.reloadAllControls()
    }

    func duplicate(_ source: ControlConfig, in context: ModelContext) {
        let copy = ControlConfig(
            name: "\(source.name) Copy",
            collectionName: source.collectionName,
            template: source.template,
            symbolName: source.symbolName,
            offSymbolName: source.offSymbolName,
            statusLabel: source.statusLabel,
            onLabel: source.onLabel,
            offLabel: source.offLabel,
            actionHint: source.actionHint,
            tint: source.tint,
            isOn: false,
            requiresUnlock: source.requiresUnlock,
            confirmDestructive: source.confirmDestructive,
            actions: source.actions
        )
        context.insert(copy)
        saveAndReload(context)
    }

    func delete(_ control: ControlConfig, in context: ModelContext) {
        context.delete(control)
        saveAndReload(context)
    }

    func runNow(_ control: ControlConfig, in context: ModelContext) async {
        guard !runningControlIDs.contains(control.id) else { return }
        runningControlIDs.insert(control.id)
        defer { runningControlIDs.remove(control.id) }

        let targetState: Bool? = control.template == .toggle ? !control.isOn : nil
        let result = await ActionExecutor.shared.executeSequence(control.actions, targetState: targetState)
        if let targetState, result.succeeded {
            control.isOn = targetState
        }
        control.lastStatusMessage = result.summary
        control.lastRunAt = .now
        control.updatedAt = .now
        saveAndReload(context)
        if !result.succeeded {
            errorMessage = result.summary
        }
    }

    func saveAndReload(_ context: ModelContext) {
        do {
            try context.save()
            reloadControlCenter()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
