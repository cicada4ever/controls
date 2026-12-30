import SwiftUI

struct IntroductionView: View {
    let onContinue: () -> Void

    var body: some View {
        NavigationStack {
            VStack(spacing: 28) {
                Spacer(minLength: 24)

                Image(systemName: "switch.2")
                    .font(.system(size: 48, weight: .medium))
                    .symbolRenderingMode(.hierarchical)
                    .frame(width: 104, height: 104)
                    .background(.quaternary, in: RoundedRectangle(cornerRadius: 30, style: .continuous))

                VStack(spacing: 10) {
                    Text("Your controls.\nRight where you need them.")
                        .font(.largeTitle.bold())
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                    Text("Create simple controls, run them from the app, and add them to Control Center.")
                        .font(.body)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: 320)
                }

                VStack(alignment: .leading, spacing: 18) {
                    introductionRow("plus", title: "Create", detail: "Build a button or toggle.")
                    introductionRow("switch.2", title: "Add to Control Center", detail: "Choose Controls in Apple's Control Gallery.")
                    introductionRow("waveform.path", title: "See the result", detail: "Check the latest run status here.")
                }
                .frame(maxWidth: 360, alignment: .leading)
                .padding(20)
                .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))

                Spacer(minLength: 16)

                Button(action: onContinue) {
                    Text("Get Started")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .padding(.bottom, 12)
            }
            .padding(.horizontal, 24)
            .padding(.top, 20)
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
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(.headline)
                Text(detail).font(.subheadline).foregroundStyle(.secondary)
            }
        }
    }
}
