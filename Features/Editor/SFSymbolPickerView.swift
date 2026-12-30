import SwiftUI

struct SFSymbolPickerView: View {
    @Environment(\.dismiss) private var dismiss
    @Binding var selectedSymbol: String
    @State private var searchText = ""

    private var matchingSymbols: [String] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        let symbols = AppConstants.curatedSymbols
        guard !query.isEmpty else { return symbols }
        return symbols.filter { $0.localizedCaseInsensitiveContains(query) }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    if matchingSymbols.isEmpty {
                        ContentUnavailableView.search(text: searchText)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 32)
                    } else {
                        GlassEffectContainer(spacing: 10) {
                            LazyVGrid(
                                columns: [GridItem(.adaptive(minimum: 58), spacing: 10)],
                                spacing: 10
                            ) {
                                ForEach(matchingSymbols, id: \.self) { symbol in
                                    symbolButton(symbol)
                                }
                            }
                        }
                    }
                }
                .padding(16)
            }
            .navigationTitle(String(localized: "Choose Symbol"))
            .navigationBarTitleDisplayMode(.inline)
            .searchable(text: $searchText, prompt: String(localized: "Filter symbols"))
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(String(localized: "Cancel")) { dismiss() }
                }
            }
        }
    }

    private func symbolButton(_ symbol: String) -> some View {
        let isSelected = selectedSymbol == symbol
        return Button {
            selectedSymbol = symbol
            dismiss()
        } label: {
            Image(systemName: symbol)
                .font(.title2)
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(isSelected ? Color.accentColor : .primary)
                .frame(width: 56, height: 56)
                .glassEffect(isSelected ? LiquidGlassMaterial.interactive : LiquidGlassMaterial.regular,
                             in: .rect(cornerRadius: 16))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(symbol.replacingOccurrences(of: ".fill", with: "").replacingOccurrences(of: ".", with: " ")))
        .accessibilityHint(isSelected ? String(localized: "Selected") : String(localized: "Double-tap to select this symbol."))
        .accessibilityAddTraits(isSelected ? [.isSelected] : [])
    }
}
