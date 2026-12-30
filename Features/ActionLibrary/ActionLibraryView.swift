import SwiftUI

struct ActionLibraryView: View {
    @State private var query = ""

    private var grouped: [(ActionCategory, [ActionDefinition])] {
        ActionRegistry.groupedByCategory().compactMap { category, items in
            let matches = query.isEmpty ? items : items.filter {
                $0.title.localizedCaseInsensitiveContains(query)
                    || $0.summary.localizedCaseInsensitiveContains(query)
                    || category.displayName.localizedCaseInsensitiveContains(query)
            }
            return matches.isEmpty ? nil : (category, matches)
        }
    }

    var body: some View {
        NavigationStack {
            Group {
                if grouped.isEmpty {
                    ContentUnavailableView.search(text: query)
                } else {
                    ScrollView {
                        LazyVStack(alignment: .leading, spacing: 24) {
                            ForEach(grouped, id: \.0) { category, items in
                                VStack(alignment: .leading, spacing: 10) {
                                    HStack(spacing: 8) {
                                        Image(systemName: category.systemImage)
                                            .foregroundStyle(.tint)
                                            .accessibilityHidden(true)
                                        Text(category.displayName)
                                            .font(.headline)
                                    }
                                    .padding(.horizontal, 2)
                                    ForEach(items) { item in
                                        actionCard(item)
                                    }
                                }
                            }
                        }
                        .padding(.horizontal, 20)
                        .padding(.vertical, 16)
                        .frame(maxWidth: 820)
                        .frame(maxWidth: .infinity)
                    }
                }
            }
            .navigationTitle(String(localized: "Action Library"))
            .searchable(text: $query, prompt: String(localized: "Search actions"))
        }
    }

    private func actionCard(_ item: ActionDefinition) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: item.systemImage)
                .font(.title3)
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(.tint)
                .frame(width: 44, height: 44)
                .glassEffect(LiquidGlassMaterial.regular, in: .circle)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 4) {
                HStack(alignment: .firstTextBaseline) {
                    Text(item.title)
                        .font(.headline)
                    Spacer(minLength: 8)
                    Text(item.backgroundSupport.badgeText)
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3)
                        .background(.quaternary, in: Capsule())
                }
                Text(item.summary)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                if let note = item.limitationNote {
                    Text(note)
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .padding(14)
        .background(.regularMaterial, in: .rect(cornerRadius: 18, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    ActionLibraryView()
}
