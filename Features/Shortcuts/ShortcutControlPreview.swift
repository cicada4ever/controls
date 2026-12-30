import SwiftUI

/// A real Liquid Glass preview of how a shortcut profile appears at each
/// Control Center tile density. Uses Apple's `glassEffect`, `GlassEffectContainer`,
/// and `glassEffectID` so shape transitions morph with the system material.
struct ShortcutControlPreview: View {
    let profile: ShortcutProfile
    let sizeMode: ShortcutDisplaySize
    @Namespace private var glassNamespace

    var body: some View {
        GlassEffectContainer(spacing: 24) {
            Group {
                switch sizeMode {
                case .compact:
                    compactTile
                case .regular, .automatic:
                    regularTile
                case .detailed:
                    detailedTile
                }
            }
            .glassEffect(LiquidGlassMaterial.regular, in: .rect(cornerRadius: 22))
            .glassEffectID(profile.id, in: glassNamespace)
            .animation(.snappy, value: profile.state)
            .animation(.snappy, value: sizeMode)
        }
    }

    private var compactTile: some View {
        VStack(spacing: 8) {
            Image(systemName: profile.activeSymbol)
                .font(.system(size: 30, weight: .semibold))
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(profile.activeTint.systemColor)
            Text(profile.compactValueText)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.primary)
                .lineLimit(1)
        }
        .frame(width: 96, height: 96)
    }

    private var regularTile: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Image(systemName: profile.activeSymbol)
                    .font(.title2.weight(.semibold))
                    .symbolRenderingMode(.hierarchical)
                    .foregroundStyle(profile.activeTint.systemColor)
                Spacer()
                Circle()
                    .fill(profile.activeTint.systemColor)
                    .frame(width: 8, height: 8)
            }
            Spacer(minLength: 0)
            Text(profile.normalizedName)
                .font(.headline)
                .foregroundStyle(.primary)
                .lineLimit(1)
            Text(profile.compactValueText)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
        .padding(14)
        .frame(width: 168, height: 132, alignment: .topLeading)
    }

    private var detailedTile: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Image(systemName: profile.activeSymbol)
                    .font(.title.weight(.semibold))
                    .symbolRenderingMode(.hierarchical)
                    .foregroundStyle(profile.activeTint.systemColor)
                Spacer()
                Text(profile.state.displayName)
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(profile.activeTint.systemColor)
            }
            Text(profile.normalizedName)
                .font(.headline)
                .foregroundStyle(.primary)
                .lineLimit(2)
            Text(profile.expandedValueText)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .lineLimit(3)
            Spacer(minLength: 0)
            HStack {
                Label("\(profile.runCount)", systemImage: "number")
                Spacer()
                Text(profile.token)
                    .lineLimit(1)
            }
            .font(.caption2.monospaced())
            .foregroundStyle(.tertiary)
        }
        .padding(16)
        .frame(width: 240, height: 196, alignment: .topLeading)
    }
}
