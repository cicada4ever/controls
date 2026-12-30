import SwiftUI

struct IntroductionView: View {
    let onContinue: () -> Void

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 28) {
                    Image(systemName: "switch.2")
                        .font(.system(size: 48, weight: .medium))
                        .symbolRenderingMode(.hierarchical)
                        .frame(width: 104, height: 104)
                        .background(.quaternary, in: RoundedRectangle(cornerRadius: 30, style: .continuous))
                        .padding(.top, 28)
                        .accessibilityHidden(true)

                    VStack(spacing: 10) {
                        Text("Your controls.\nRight where you need them.")
                            .font(.largeTitle.bold())
                            .multilineTextAlignment(.center)
                            .fixedSize(horizontal: false, vertical: true)
                        Text("Create simple controls, run them from the app, and add them to Control Center.")
                            .font(.body)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                            .frame(maxWidth: 340)
                    }

                    VStack(alignment: .leading, spacing: 16) {
                        introductionRow("plus", title: "Create", detail: "Build a button or toggle.")
                        Divider()
                        introductionRow("switch.2", title: "Add to Control Center", detail: "Choose Controls in Apple's Control Gallery.")
                        Divider()
                        introductionRow("waveform.path", title: "See the result", detail: "Check the latest run status here.")
                    }
                    .frame(maxWidth: 380, alignment: .leading)
                    .padding(.vertical, 8)

                    Text("Controls uses Apple's supported system APIs. It does not run arbitrary Shortcuts from your library.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: 340)
                        .padding(.bottom, 24)
                }
                .frame(maxWidth: 520)
                .frame(maxWidth: .infinity)
                .padding(.horizontal, 24)
            }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                Button(action: onContinue) {
                    Text("Get Started")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .frame(maxWidth: 520)
                .padding(.horizontal, 24)
                .padding(.top, 12)
                .padding(.bottom, 8)
                .frame(maxWidth: .infinity)
                .background(.background)
            }
            .background(.background)
            .toolbar(.hidden, for: .navigationBar)
        }
        .interactiveDismissDisabled()
    }

    private func introductionRow(_ symbol: String, title: String, detail: String) -> some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: symbol)
                .font(.title3)
                .frame(width: 28, height: 28)
                .foregroundStyle(.primary)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(.headline)
                Text(detail).font(.subheadline).foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}
