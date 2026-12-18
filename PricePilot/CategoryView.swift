import SwiftUI

struct CategoryView: View {
    let category: ProductCategory
    let onSearch: (String) -> Void
    @State private var query = ""
    @FocusState private var searchFocused: Bool

    private var term: String { query.trimmingCharacters(in: .whitespacesAndNewlines) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: PilotSpacing.extraLarge) {
                VStack(alignment: .leading, spacing: PilotSpacing.small) {
                    searchField
                    Text("Searching only \(category.stores.count) \(Text(category.name)) stores")
                        .font(PilotFont.caption).foregroundStyle(PilotColor.savings)
                        .padding(.horizontal, PilotSpacing.large)
                }
                VStack(alignment: .leading, spacing: PilotSpacing.medium) {
                    Text("Popular").font(PilotFont.headline).foregroundStyle(PilotColor.ink)
                    LazyVStack(spacing: PilotSpacing.small) {
                        ForEach(Array(category.popularProducts.enumerated()), id: \.element) { index, product in
                            Button { onSearch(product) } label: {
                                productRow(product)
                            }
                            .buttonStyle(PressableButtonStyle())
                            .accessibilityHint("Search this product")
                            .appearAnimation(index: index)
                        }
                    }
                }
            }
            .frame(maxWidth: PilotSize.contentWidth)
            .frame(maxWidth: .infinity)
            .padding(.horizontal, PilotSpacing.screen)
            .padding(.vertical, PilotSpacing.large)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(PilotColor.background)
        .navigationTitle(Text(category.name))
        .navigationBarTitleDisplayMode(.large)
        .toolbar(.visible, for: .navigationBar)
    }

    private var searchField: some View {
        HStack(spacing: PilotSpacing.medium) {
            Image(systemName: "magnifyingglass").font(PilotFont.headline).foregroundStyle(PilotColor.muted)
            TextField("Search in \(Text(category.name))", text: $query)
                .font(PilotFont.body)
                .textInputAutocapitalization(.never).autocorrectionDisabled()
                .focused($searchFocused).submitLabel(.search)
                .onSubmit(searchTyped)
            if !query.isEmpty {
                Button { query = "" } label: {
                    Image(systemName: "xmark.circle.fill").foregroundStyle(PilotColor.muted)
                }
                .accessibilityLabel("Clear search")
                Button(action: searchTyped) {
                    Image(systemName: "arrow.right")
                        .font(PilotFont.headline).foregroundStyle(PilotColor.ink)
                        .frame(width: 38, height: 38)
                        .background(PilotColor.sky, in: Circle())
                }
                .buttonStyle(PressableButtonStyle())
                .accessibilityLabel("Search selected stores")
            }
        }
        .padding(.leading, PilotSpacing.extraLarge)
        .padding(.trailing, PilotSpacing.small)
        .frame(height: PilotSize.field)
        .background(.white, in: Capsule())
        .overlay(Capsule().strokeBorder(searchFocused ? PilotColor.sky : PilotColor.searchBorder, lineWidth: 2))
        .smoothAnimation(PilotMotion.quick, value: query.isEmpty)
        .smoothAnimation(PilotMotion.quick, value: searchFocused)
    }

    private func productRow(_ product: String) -> some View {
        HStack(spacing: PilotSpacing.medium) {
            Image(systemName: "magnifyingglass").foregroundStyle(PilotColor.muted)
            Text(verbatim: product).foregroundStyle(PilotColor.ink).lineLimit(1)
            Spacer()
            Image(systemName: "chevron.right").font(PilotFont.caption).foregroundStyle(PilotColor.muted)
        }
        .font(PilotFont.body)
        .padding(.horizontal, PilotSpacing.large)
        .frame(height: PilotSize.field)
        .cardStyle()
    }

    private func searchTyped() {
        guard !term.isEmpty else { return }
        searchFocused = false
        onSearch(term)
    }
}
