import SwiftUI

struct ActionLibraryView: View {
    @Bindable var viewModel: ControlStoreViewModel
    @State private var query = ""

    private var grouped: [(ActionCategory, [ActionDefinition])] {
        ActionRegistry.groupedByCategory().compactMap { category, items in
            let matches = query.isEmpty ? items : items.filter {
                $0.title.localizedCaseInsensitiveContains(query)
                    || $0.summary.localizedCaseInsensitiveContains(query)
            }
            return matches.isEmpty ? nil : (category, matches)
        }
    }

    var body: some View {
        NavigationStack {
            List {
                ForEach(grouped, id: \.0) { category, items in
                    Section(category.displayName) {
                        ForEach(items) { item in
                            VStack(alignment: .leading, spacing: 4) {
                                HStack {
                                    Label(item.title, systemImage: item.systemImage)
                                        .font(.headline)
                                    Spacer()
                                    Text(item.backgroundSupport.badgeText)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                Text(item.summary)
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                                if let note = item.limitationNote {
                                    Text(note)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                            .padding(.vertical, 2)
                        }
                    }
                }
            }
            .navigationTitle("Action Library")
            .searchable(text: $query, prompt: "Search actions")
            .overlay {
                if grouped.isEmpty {
                    ContentUnavailableView.search(text: query)
                }
            }
        }
    }
}
