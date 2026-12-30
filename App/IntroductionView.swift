import SwiftUI

struct IntroductionView: View {
    let onContinue: () -> Void
    @State private var heroExpanded = false
    @Namespace private var glassNamespace

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 28) {
                    GlassEffectContainer(spacing: 24) {
                        HStack(spacing: 16) {
                            Image(systemName: "switch.2")
                                .font(.system(size: 44, weight: .medium))
                                .symbolRenderingMode(.hierarchical)
                                .foregroundStyle(.tint)
                                .frame(width: heroExpanded ? 116 : 96, height: 96)
                                .glassEffect(LiquidGlassMaterial.regular, in: .rect(cornerRadius: 28))
                                .glassEffectID("hero", in: glassNamespace)
                            if heroExpanded {
                                Image(systemName: "app.connected.to.app.below.fill")
                                    .font(.system(size: 30, weight: .medium))
                                    .symbolRenderingMode(.hierarchical)
                                    .foregroundStyle(.green)
                                    .frame(width: 76, height: 76)
                                    .glassEffect(LiquidGlassMaterial.regular, in: .rect(cornerRadius: 24))
                                    .glassEffectID("shortcuts", in: glassNamespace)
                                    .glassEffectTransition(.materialize)
                            }
                        }
                        .padding(.top, 28)
                        .animation(.snappy, value: heroExpanded)
                    }
                    .onTapGesture { heroExpanded.toggle() }
                    .accessibilityHidden(true)

                    VStack(spacing: 10) {
                        Text(String(localized: "Your controls.\nRight where you need them."))
                            .font(.largeTitle.bold())
                            .multilineTextAlignment(.center)
                            .fixedSize(horizontal: false, vertical: true)
                        Text(String(localized: "Create custom buttons and toggles, connect Apple Shortcuts with live state, and add them to Control Center — all built with Apple's Liquid Glass design."))
                            .font(.body)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                            .frame(maxWidth: 360)
                    }

                    VStack(alignment: .leading, spacing: 16) {
                        introductionRow("plus", title: String(localized: "Create"), detail: String(localized: "Build a button or toggle, or set up a Shortcuts profile."))
                        Divider()
                        introductionRow("app.connected.to.app.below.fill", title: String(localized: "Run Apple Shortcuts"), detail: String(localized: "Trigger your own shortcuts from Control Center with live state and dynamic tile sizes, without opening any app."))
                        Divider()
                        introductionRow("widget.large", title: String(localized: "Add to Control Center"), detail: String(localized: "Choose Controls in Apple's Control Gallery and resize each tile."))
                    }
                    .frame(maxWidth: 420, alignment: .leading)
                    .padding(.vertical, 8)
                }
                .frame(maxWidth: 520)
                .frame(maxWidth: .infinity)
                .padding(.horizontal, 24)
            }
            .backgroundExtensionEffect()
            .safeAreaInset(edge: .bottom, spacing: 0) {
                Button(action: onContinue) {
                    Text(String(localized: "Get Started"))
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.glassProminent)
                .controlSize(.large)
                .frame(maxWidth: 520)
                .padding(.horizontal, 24)
                .padding(.top, 12)
                .padding(.bottom, 8)
                .frame(maxWidth: .infinity)
            }
            .toolbar(.hidden, for: .navigationBar)
        }
        .interactiveDismissDisabled()
    }

    private func introductionRow(_ symbol: String, title: String, detail: String) -> some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: symbol)
                .font(.title3)
                .frame(width: 28, height: 28)
                .foregroundStyle(.tint)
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
