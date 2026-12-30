import SwiftUI
import UIKit

/// Step-by-step setup using only Apple's public Shortcuts, Control Center,
/// WidgetKit ControlWidget and App Intents surfaces.
struct ShortcutSetupGuideView: View {
    @Environment(\.dismiss) private var dismiss
    let profile: ShortcutProfile?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    VStack(alignment: .leading, spacing: 8) {
                        Image(systemName: "app.connected.to.app.below.fill")
                            .font(.system(size: 40))
                            .symbolRenderingMode(.hierarchical)
                            .foregroundStyle(.tint)
                        Text(String(localized: "Shortcuts in Control Center"))
                            .font(.largeTitle.weight(.bold))
                        Text(String(localized: "Tap a control in Control Center to post a token notification. A Shortcuts automation matches that token, runs your shortcut, and reports back to update the control's live state — without opening any app."))
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }

                    step(
                        number: 1,
                        title: String(localized: "Allow Notifications"),
                        detail: String(localized: "Turn on notifications for Controls so it can deliver the trigger token to your Shortcuts automation.")
                    )

                    step(
                        number: 2,
                        title: String(localized: "Create Your Shortcut"),
                        detail: String(localized: "In the Shortcuts app, build the shortcut you want to run from Control Center. Any action available in Shortcuts can be used.")
                    )

                    VStack(alignment: .leading, spacing: 8) {
                        step(
                            number: 3,
                            title: String(localized: "Add a Notification Automation"),
                            detail: String(localized: "In Shortcuts → Automations → Create Personal Automation → Receive Notification → From: Controls. Set Body Contains to the START token below, then choose your shortcut. Create a separate automation using the STOP token if you want a stop action.")
                        )
                        if let profile {
                            tokenCard("\(profile.token)-START", title: String(localized: "Start token"))
                            tokenCard("\(profile.token)-STOP", title: String(localized: "Stop token"))
                        } else {
                            Text(String(localized: "Your profile's unique token appears here after you create a profile."))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }

                    step(
                        number: 4,
                        title: String(localized: "Report the Result Back"),
                        detail: String(localized: "At the end of your shortcut, add the Controls action 'Set Shortcut Control State'. Choose your profile and set State to Completed or Needs Attention, with an optional title and detail. Control Center updates instantly.")
                    )

                    step(
                        number: 5,
                        title: String(localized: "Add the Control"),
                        detail: String(localized: "Open Control Center, tap +, choose Add a Control, then select 'Shortcut Button' or 'Shortcut Toggle' from Controls and pick your profile. Control Center lets you resize the tile to small, medium, or large.")
                    )

                    VStack(alignment: .leading, spacing: 6) {
                        Label(String(localized: "Apple API Boundary"), systemImage: "info.circle")
                            .font(.headline)
                        Text(String(localized: "Apple does not expose a public API for an app or Control Center control to enumerate and run arbitrary personal shortcuts. Control Center profiles therefore use the notification-automation bridge above. Controls never reads a shortcut's internal actions or parameters."))
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                    .padding(14)
                    .background(.regularMaterial, in: .rect(cornerRadius: 16, style: .continuous))
                }
                .padding(20)
                .frame(maxWidth: 680)
                .frame(maxWidth: .infinity)
            }
            .navigationTitle(String(localized: "Setup Guide"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(String(localized: "Done")) { dismiss() }
                }
            }
        }
    }

    private func step(number: Int, title: String, detail: String) -> some View {
        HStack(alignment: .top, spacing: 14) {
            Text("\(number)")
                .font(.headline.monospacedDigit())
                .foregroundStyle(.primary)
                .frame(width: 32, height: 32)
                .background(.quaternary, in: Circle())
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.headline)
                Text(detail)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .accessibilityElement(children: .combine)
    }

    private func tokenCard(_ token: String, title: String) -> some View {
        HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(token)
                    .font(.subheadline.monospaced().weight(.semibold))
                    .textSelection(.enabled)
            }
            Spacer()
            Button {
                UIPasteboard.general.string = token
            } label: {
                Label(String(localized: "Copy"), systemImage: "doc.on.clipboard")
            }
            .buttonStyle(.borderless)
        }
        .padding(12)
        .background(.regularMaterial, in: .rect(cornerRadius: 14, style: .continuous))
    }
}
