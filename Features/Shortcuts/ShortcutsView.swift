import SwiftData
import SwiftUI
import UIKit

struct ShortcutsView: View {
    @Bindable var viewModel: ShortcutBridgeViewModel
    @State private var activeSheet: ShortcutSheet?
    @State private var profileToDelete: ShortcutProfile?
    @State private var previewSize: ShortcutDisplaySize = .regular

    private enum ShortcutSheet: Identifiable {
        case editor(ShortcutProfile?)
        case setup
        case guide(ShortcutProfile)

        var id: String {
            switch self {
            case .editor(let profile): "editor-\(profile?.id.uuidString ?? "new")"
            case .setup: "setup"
            case .guide(let profile): "guide-\(profile.id.uuidString)"
            }
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                if !viewModel.notificationsEnabled {
                    permissionBanner
                }

                if let featured = viewModel.profiles.first {
                    previewSection(featured)
                }

                if viewModel.profiles.isEmpty {
                    emptyState
                } else {
                    profileList
                    if !viewModel.snapshot.events.isEmpty {
                        recentActivity
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 16)
            .frame(maxWidth: 820)
            .frame(maxWidth: .infinity)
        }
        .searchable(text: $viewModel.searchText, prompt: String(localized: "Find a shortcut profile"))
        .navigationTitle(String(localized: "Shortcuts"))
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button {
                    activeSheet = .setup
                } label: {
                    Image(systemName: "questionmark.circle")
                }
                .accessibilityLabel(String(localized: "How Shortcuts Work"))
            }
            ToolbarSpacer(.fixed, placement: .topBarTrailing)
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    activeSheet = .editor(nil)
                } label: {
                    Image(systemName: "plus")
                }
                .accessibilityLabel(String(localized: "Add Shortcut Profile"))
            }
        }
        .sheet(item: $activeSheet) { sheet in
            switch sheet {
            case .editor(let profile):
                ShortcutEditorView(existing: profile) { saved in
                    viewModel.save(saved)
                }
            case .setup:
                ShortcutSetupGuideView(profile: nil)
            case .guide(let profile):
                ShortcutSetupGuideView(profile: profile)
            }
        }
        .confirmationDialog(
            String(localized: "Delete Shortcut Profile?"),
            isPresented: Binding(
                get: { profileToDelete != nil },
                set: { if !$0 { profileToDelete = nil } }
            ),
            titleVisibility: .visible
        ) {
            if let target = profileToDelete {
                Button(String(localized: "Delete"), role: .destructive) {
                    viewModel.delete(target)
                    profileToDelete = nil
                }
            }
            Button(String(localized: "Cancel"), role: .cancel) { profileToDelete = nil }
        } message: {
            Text(String(localized: "Any Control Center control using this profile will need to be reconfigured."))
        }
        .alert(String(localized: "Shortcuts Error"), isPresented: Binding(
            get: { viewModel.errorMessage != nil },
            set: { if !$0 { viewModel.errorMessage = nil } }
        )) {
            Button(String(localized: "OK"), role: .cancel) { viewModel.errorMessage = nil }
        } message: {
            Text(viewModel.errorMessage ?? "")
        }
        .task {
            await viewModel.startMonitoring()
        }
        .onDisappear {
            viewModel.stopMonitoring()
        }
    }

    private var permissionBanner: some View {
        HStack(spacing: 12) {
            Image(systemName: "bell.badge")
                .font(.title3)
                .foregroundStyle(.orange)
            VStack(alignment: .leading, spacing: 3) {
                Text(String(localized: "Notifications Needed"))
                    .font(.headline)
                Text(String(localized: "Controls uses a local notification token to trigger your Shortcuts automation without opening an app."))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 8)
            Button(String(localized: "Enable")) {
                Task { await viewModel.requestNotificationPermission() }
            }
            .buttonStyle(.glass)
        }
        .padding(14)
        .background(.regularMaterial, in: .rect(cornerRadius: 18, style: .continuous))
    }

    private func previewSection(_ profile: ShortcutProfile) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(String(localized: "Live Control Preview"))
                        .font(.headline)
                    Text(String(localized: "Real Liquid Glass · dynamic state and size"))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Picker(String(localized: "Preview Size"), selection: $previewSize) {
                    ForEach([ShortcutDisplaySize.compact, .regular, .detailed], id: \.self) { size in
                        Text(size.displayName).tag(size)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .frame(maxWidth: 240)
            }

            ShortcutControlPreview(profile: profile, sizeMode: previewSize)
                .frame(maxWidth: .infinity, minHeight: 210)
                .background(.quaternary.opacity(0.35), in: .rect(cornerRadius: 26, style: .continuous))
        }
    }

    private var emptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "app.connected.to.app.below.fill")
                .font(.system(size: 44))
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(.tint)
            Text(String(localized: "Run Apple Shortcuts from Control Center"))
                .font(.title3.weight(.semibold))
                .multilineTextAlignment(.center)
            Text(String(localized: "Create a profile, then pair it with a Shortcuts notification automation. Your shortcut runs with no app opening, and its result updates the control's live state and size."))
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 420)
            HStack(spacing: 10) {
                Button(String(localized: "Add Profile")) { activeSheet = .editor(nil) }
                    .buttonStyle(.glassProminent)
                Button(String(localized: "How It Works")) { activeSheet = .setup }
                    .buttonStyle(.glass)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 32)
    }

    private var profileList: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(String(localized: "Shortcut Profiles"))
                .font(.headline)
            ForEach(viewModel.profiles) { profile in
                profileRow(profile)
            }
        }
    }

    private func profileRow(_ profile: ShortcutProfile) -> some View {
        let isRunning = profile.state == .running
        return HStack(spacing: 14) {
            Button {
                activeSheet = .editor(profile)
            } label: {
                HStack(spacing: 14) {
                    Image(systemName: profile.activeSymbol)
                        .font(.title2)
                        .symbolRenderingMode(.hierarchical)
                        .foregroundStyle(profile.activeTint.systemColor)
                        .frame(width: 44, height: 44)
                        .background(profile.activeTint.systemColor.opacity(0.14), in: Circle())
                        .accessibilityHidden(true)

                    VStack(alignment: .leading, spacing: 3) {
                        Text(profile.normalizedName)
                            .font(.headline)
                            .foregroundStyle(.primary)
                        HStack(spacing: 6) {
                            Text(profile.state.displayName)
                                .foregroundStyle(profile.activeTint.systemColor)
                            Text("·")
                            Text(profile.sizeMode.displayName)
                            Text("·")
                            Text(profile.token)
                                .monospaced()
                        }
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        if !profile.expandedValueText.isEmpty {
                            Text(profile.expandedValueText)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                        }
                    }
                    Spacer(minLength: 8)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityHint(String(localized: "Opens this shortcut profile's settings"))

            Button {
                if isRunning {
                    Task { await viewModel.stop(profile) }
                } else {
                    Task { await viewModel.run(profile) }
                }
            } label: {
                Group {
                    if isRunning {
                        ProgressView()
                    } else {
                        Image(systemName: "play.fill")
                            .font(.body.weight(.semibold))
                    }
                }
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
            }
            .buttonStyle(.glass)
            .accessibilityLabel(isRunning
                ? "\(String(localized: "Stop")) \(profile.normalizedName)"
                : "\(String(localized: "Run")) \(profile.normalizedName)")
        }
        .padding(.vertical, 8)
        .padding(.horizontal, 12)
        .background(.regularMaterial, in: .rect(cornerRadius: 18, style: .continuous))
        .contextMenu {
            Button(String(localized: "Edit"), systemImage: "pencil") { activeSheet = .editor(profile) }
            Button(String(localized: "Setup Guide"), systemImage: "questionmark.circle") { activeSheet = .guide(profile) }
            Button(String(localized: "Copy Trigger Token"), systemImage: "doc.on.clipboard") {
                UIPasteboard.general.string = profile.token
            }
            Button(String(localized: "Reset State"), systemImage: "arrow.counterclockwise") {
                viewModel.resetState(profile)
            }
            Button(String(localized: "Duplicate"), systemImage: "plus.square.on.square") {
                viewModel.duplicate(profile)
            }
            Button(String(localized: "Delete"), systemImage: "trash", role: .destructive) {
                profileToDelete = profile
            }
        }
    }

    private var recentActivity: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(String(localized: "Recent Activity"))
                .font(.headline)
            ForEach(viewModel.snapshot.events.prefix(6)) { event in
                HStack(spacing: 10) {
                    Image(systemName: event.state.symbolName)
                        .foregroundStyle(event.state == .failure ? .orange : .secondary)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(event.profileName)
                            .font(.subheadline.weight(.medium))
                        Text(event.message)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Text(event.date, style: .relative)
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                }
                .padding(.vertical, 4)
            }
        }
    }
}

#Preview {
    ShortcutsView(viewModel: ShortcutBridgeViewModel())
}
