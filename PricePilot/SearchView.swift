import SwiftUI
import StoreKit
import SwiftData

private enum SearchScreen { case home, results }

private enum SearchWait { case short, long, slow }

struct SearchView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.scenePhase) private var phase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.requestReview) private var requestReview
    @StateObject private var savings = SavingsLedger()
    @StateObject private var state = SearchState()
    @Query(sort: \SearchRecord.date, order: .reverse) private var history: [SearchRecord]
    @State private var query = ""
    @State private var category: ProductCategory = .all
    @State private var screen: SearchScreen = .home
    @State private var priceOrder: PriceOrder = .lowToHigh
    @State private var searchTask: Task<Void, Never>?
    @State private var expanded = false
    @State private var showingAbout = false
    @State private var selectedOffer: LaptopOffer?
    @State private var showingReview = false
    @State private var showingTip = false
    @State private var wait = SearchWait.short
    @State private var reviewRated = false
    @GestureState private var sheetDrag: CGFloat = 0
    @AppStorage(AppLanguage.storageKey) private var language = AppLanguage.english.rawValue
    @FocusState private var searchFocused: Bool

    private let columns = Array(repeating: GridItem(.flexible(), spacing: PilotSpacing.medium), count: 3)
    private var stores: [Retailer] { category.stores }
    private var term: String { query.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var recentQueries: [String] {
        var seen = Set<String>()
        return Array(history.map(\.query).filter { seen.insert($0.lowercased()).inserted }.prefix(6))
    }
    private var savedLabel: LocalizedStringKey { savings.community == nil ? "You saved" : "Saved across Sri Lanka" }
    private var savedAmount: Int { savings.community ?? savings.total }

    var body: some View {
        NavigationStack {
            ZStack {
                if screen == .results {
                    SkyWash()
                } else {
                    PilotColor.background.ignoresSafeArea()
                }
                if screen == .results && state.searching {
                    loading.transition(.opacity.combined(with: .scale(scale: 0.98)))
                } else if screen == .results {
                    scrollable { results }
                        .transition(.asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity), removal: .opacity))
                } else {
                    home.transition(.opacity)
                }
            }
            .smoothAnimation(value: screen)
            .smoothAnimation(value: state.searching)
            .smoothAnimation(value: searchFocused)
            .sensoryFeedback(trigger: state.searching) { wasSearching, isSearching in
                wasSearching && !isSearching && !state.offers.isEmpty ? .success : nil
            }
            .toolbar(.hidden, for: .navigationBar)
        }
        .overlay {
            if showingTip {
                ZStack {
                    Color.black.opacity(0.45).ignoresSafeArea()
                        .onTapGesture { showingTip = false }
                    TipCard(
                        onUnderstand: {
                            TipPrompt.markSeen()
                            showingTip = false
                        },
                        onClose: { showingTip = false }
                    )
                    .padding(PilotSpacing.screen)
                    .transition(.scale(scale: 0.92).combined(with: .opacity))
                }
                .transition(.opacity)
            }
        }
        .smoothAnimation(value: showingTip)
        .onAppear { if !TipPrompt.seen() { showingTip = true } }
        .environmentObject(savings)
        .sheet(item: $savings.prompt) { visit in
            SavingsSheet(visit: visit, ledger: savings)
        }
        .sheet(isPresented: $showingAbout) { DeveloperView() }
        .sheet(isPresented: $showingReview, onDismiss: finishReview) {
            ReviewSheet(
                onRate: {
                    reviewRated = true
                    showingReview = false
                },
                onNotNow: { showingReview = false }
            )
        }
        .onChange(of: state.searching) { wasSearching, isSearching in
            if wasSearching && !isSearching && !state.offers.isEmpty { ReviewPrompt.recordSearch() }
        }
        .onChange(of: screen) { previous, next in
            if previous == .results && next == .home { askForReview() }
        }
        .sheet(item: $selectedOffer) { offer in
            OfferSheet(offer: offer, suggestion: offer.id == lowestOffer?.id ? potentialSaving : nil)
                .environmentObject(savings)
        }
        .onChange(of: phase, initial: true) { _, next in
            if next == .background { savings.left = true }
            if next == .active { savings.resume() }
        }
        .preferredColorScheme(.light)
        .tint(PilotColor.ink)
    }

    private func scrollable<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        ScrollView {
            content()
                .frame(maxWidth: PilotSize.contentWidth).frame(maxWidth: .infinity)
                .padding(.horizontal, PilotSpacing.screen)
                .padding(.vertical, PilotSpacing.large)
        }
        .scrollDismissesKeyboard(.interactively)
    }

    private var home: some View {
        VStack(spacing: 0) {
            hero
            categorySheet
        }
        .smoothAnimation(value: query.isEmpty)
        .smoothAnimation(.spring(response: 0.45, dampingFraction: 0.82), value: expanded)
        .sensoryFeedback(.selection, trigger: expanded)
    }

    private var categorySheet: some View {
        let sheetShape = UnevenRoundedRectangle(topLeadingRadius: 28, topTrailingRadius: 28, style: .continuous)
        return VStack(spacing: 0) {
            Capsule()
                .fill(PilotColor.ink.opacity(0.18))
                .frame(width: 40, height: 5)
                .frame(maxWidth: .infinity)
                .frame(height: 28)
                .contentShape(Rectangle())
                .gesture(sheetGesture)
                .onTapGesture { expanded.toggle() }
                .accessibilityElement()
                .accessibilityLabel(expanded ? "Show fewer categories" : "Show all categories")
                .accessibilityAddTraits(.isButton)
            ScrollView {
                VStack(alignment: .leading, spacing: PilotSpacing.extraLarge) {
                    if query.isEmpty && !recentQueries.isEmpty {
                        recentSearches.transition(.opacity.combined(with: .move(edge: .top)))
                    }
                    categories
                }
                .frame(maxWidth: PilotSize.contentWidth)
                .padding(.horizontal, PilotSpacing.screen)
                .padding(.top, PilotSpacing.small)
                .padding(.bottom, PilotSpacing.large)
                .frame(maxWidth: .infinity)
            }
            .scrollDismissesKeyboard(.interactively)
            .scrollBounceBehavior(.basedOnSize)
            if !searchFocused {
                savingsFooter.transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background {
            sheetShape
                .fill(PilotColor.background)
                .shadow(color: PilotColor.ink.opacity(0.1), radius: 18, y: -6)
                .padding(.bottom, -300)
        }
        .offset(y: sheetOffset)
        .padding(.top, -28)
    }

    private var sheetOffset: CGFloat {
        sheetDrag > 0 ? sheetDrag * (expanded ? 0.6 : 0.25) : max(sheetDrag * 0.3, -40)
    }

    private var sheetGesture: some Gesture {
        DragGesture(minimumDistance: 4)
            .updating($sheetDrag) { value, drag, _ in drag = value.translation.height }
            .onEnded { value in
                let travel = value.predictedEndTranslation.height
                if travel < -50 { expanded = true }
                if travel > 50 { expanded = false }
            }
    }

    private var hero: some View {
        VStack(spacing: PilotSpacing.extraLarge) {
            HStack(spacing: PilotSpacing.small) {
                MilaLogo(size: 30)
                Spacer()
                Menu {
                    Picker("Language", selection: $language) {
                        ForEach(AppLanguage.allCases) { item in
                            Text(verbatim: item.nativeName).tag(item.rawValue)
                        }
                    }
                } label: {
                    HStack(spacing: PilotSpacing.extraSmall) {
                        Image(systemName: "globe")
                        Text(verbatim: (AppLanguage(rawValue: language) ?? .english).nativeName)
                            .font(PilotFont.caption)
                    }
                    .font(PilotFont.headline).foregroundStyle(PilotColor.ink.opacity(0.7))
                    .frame(height: PilotSize.control)
                }
                .accessibilityLabel("Language")
                Button { showingAbout = true } label: {
                    Image(systemName: "info.circle")
                        .font(PilotFont.headline).foregroundStyle(PilotColor.ink.opacity(0.7))
                        .frame(width: PilotSize.control, height: PilotSize.control)
                }
                .buttonStyle(PressableButtonStyle())
                .accessibilityLabel("About Mila")
            }
            if !searchFocused && !expanded {
                VStack(spacing: PilotSpacing.medium) {
                    Text("Find the lowest price, instantly!")
                        .font(PilotFont.hero).foregroundStyle(PilotColor.ink)
                    Text("Mila compares \(Retailer.allCases.count) Sri Lankan stores for you, free.")
                        .font(PilotFont.body).foregroundStyle(PilotColor.ink.opacity(0.8))
                }
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 36)
                .padding(.top, PilotSpacing.large)
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
            searchField
                .padding(.horizontal, PilotSpacing.small)
        }
        .frame(maxWidth: PilotSize.contentWidth)
        .padding(.horizontal, PilotSpacing.screen)
        .padding(.top, PilotSpacing.small)
        .padding(.bottom, expanded || searchFocused ? 52 : 88)
        .frame(maxWidth: .infinity)
        .background { HeroBackdrop().ignoresSafeArea(edges: .top) }
    }

    private var searchField: some View {
        HStack(spacing: PilotSpacing.medium) {
            Image(systemName: "magnifyingglass").font(PilotFont.headline).foregroundStyle(PilotColor.muted)
            TextField("e.g. Samsung Galaxy Z Fold 7", text: $query)
                .font(PilotFont.body)
                .textInputAutocapitalization(.never).autocorrectionDisabled()
                .focused($searchFocused).submitLabel(.search)
                .onSubmit { searchNow() }
            if !query.isEmpty {
                Button { query = "" } label: {
                    Image(systemName: "xmark.circle.fill").foregroundStyle(PilotColor.muted)
                }
                .accessibilityLabel("Clear search")
                .transition(.scale.combined(with: .opacity))
                Button { searchNow() } label: {
                    Image(systemName: "arrow.right")
                        .font(PilotFont.headline).foregroundStyle(PilotColor.ink)
                        .frame(width: 38, height: 38)
                        .background(PilotColor.sky, in: Circle())
                }
                .buttonStyle(PressableButtonStyle())
                .accessibilityLabel(category == .all ? Text("Search all stores") : Text("Search selected stores"))
                .transition(.scale.combined(with: .opacity))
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

    private var recentSearches: some View {
        VStack(alignment: .leading, spacing: PilotSpacing.medium) {
            sectionTitle("Recent")
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: PilotSpacing.small) {
                    ForEach(recentQueries, id: \.self) { item in
                        Button { query = item; searchFocused = false } label: {
                            Label(item, systemImage: "clock.arrow.circlepath")
                                .font(PilotFont.callout).foregroundStyle(PilotColor.ink).lineLimit(1)
                                .padding(.horizontal, PilotSpacing.medium)
                                .frame(height: 38)
                                .bubble(Capsule())
                        }
                        .buttonStyle(PressableButtonStyle())
                    }
                }
            }
            .scrollClipDisabled()
        }
    }

    // Tapping the selected category again clears it, so the search goes back to all stores.
    private func select(_ item: ProductCategory) {
        category = category == item ? .all : item
    }

    private func searchNow() {
        searchFocused = false
        startSearch()
    }

    // When the list is short, the selected category is still shown so the user can see it.
    private var visibleCategories: [ProductCategory] {
        if expanded { return ProductCategory.browsable }
        let first = Array(ProductCategory.browsable.prefix(6))
        if category == .all || first.contains(category) { return first }
        return Array(first.prefix(5)) + [category]
    }

    private var categoriesHint: LocalizedStringKey {
        category == .all ? "For faster search, select a category" : "Searching only \(stores.count) \(Text(category.name)) stores"
    }

    private var categories: some View {
        VStack(alignment: .leading, spacing: PilotSpacing.large) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 2) {
                    sectionTitle("Categories")
                    Text(categoriesHint)
                        .font(PilotFont.caption)
                        .foregroundStyle(category == .all ? PilotColor.muted : PilotColor.savings)
                        .lineLimit(1)
                        .contentTransition(.opacity)
                }
                Spacer()
                Button(expanded ? LocalizedStringKey("Show less") : LocalizedStringKey("See all")) { expanded.toggle() }
                    .font(PilotFont.callout).foregroundStyle(PilotColor.ink)
                    .contentTransition(.opacity)
            }
            if category != .all {
                popularProducts
                    .id(category)
                    .transition(.opacity.combined(with: .move(edge: .top)))
            }
            LazyVGrid(columns: columns, spacing: PilotSpacing.large) {
                ForEach(Array(visibleCategories.enumerated()), id: \.element) { index, item in
                    Button { select(item) } label: {
                        CategoryCover(category: item, isSelected: item == category)
                    }
                    .buttonStyle(PressableButtonStyle())
                    .appearAnimation(index: index % 6)
                }
            }
        }
        .smoothAnimation(value: term.isEmpty)
        .smoothAnimation(PilotMotion.quick, value: category)
        .sensoryFeedback(.selection, trigger: category)
    }

    private var popularProducts: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: PilotSpacing.small) {
                ForEach(category.popularProducts, id: \.self) { product in
                    Button {
                        query = product
                        searchNow()
                    } label: {
                        Text(verbatim: product)
                            .font(PilotFont.callout).foregroundStyle(PilotColor.ink).lineLimit(1)
                            .padding(.horizontal, PilotSpacing.medium)
                            .frame(height: 38)
                            .bubble(Capsule())
                    }
                    .buttonStyle(PressableButtonStyle())
                    .accessibilityHint("Search this product")
                }
            }
        }
        .scrollClipDisabled()
    }

    private var savingsFooter: some View {
        HStack {
            TimelineView(.everyMinute) { timeline in
                Text("Updated at: \(timeline.date.formatted(date: .omitted, time: .shortened))")
                    .foregroundStyle(PilotColor.muted)
            }
            Spacer()
            if savedAmount > 0 {
                HStack(spacing: PilotSpacing.extraSmall) {
                    Text(savedLabel).foregroundStyle(PilotColor.muted)
                    Text(Decimal(savedAmount).lkr)
                        .foregroundStyle(PilotColor.savings)
                        .contentTransition(.numericText(value: Double(savedAmount)))
                }
                .smoothAnimation(value: savedAmount)
            }
        }
        .font(PilotFont.callout)
        .monospacedDigit()
        .padding(.horizontal, PilotSpacing.screen)
        .padding(.vertical, PilotSpacing.medium)
        .background(PilotColor.background)
        .overlay(alignment: .top) { Rectangle().fill(PilotColor.line).frame(height: 1) }
        .accessibilityElement(children: .combine)
    }

    private var loading: some View {
        VStack(spacing: PilotSpacing.extraLarge) {
            RadarView(stores: stores, pending: state.pending, offers: state.offers)
            VStack(spacing: PilotSpacing.extraSmall) {
                Text("Finding the lowest prices").font(PilotFont.title).foregroundStyle(PilotColor.ink)
                Text("\(term) · \(Text(category.name))")
                    .font(PilotFont.caption).foregroundStyle(PilotColor.muted).lineLimit(1)
            }
            .multilineTextAlignment(.center)
            if wait != .short {
                waitCard
                    .id(wait)
                    .transition(.opacity.combined(with: .move(edge: .bottom)))
            }
        }
        .smoothAnimation(value: wait)
        .task {
            wait = .short
            do { try await Task.sleep(for: .seconds(6)) } catch { return }
            wait = .long
            do { try await Task.sleep(for: .seconds(14)) } catch { return }
            wait = .slow
        }
        .padding(.horizontal, PilotSpacing.screen)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .overlay(alignment: .topLeading) {
            Button { cancelSearch() } label: {
                Text("Cancel")
                    .font(PilotFont.callout).foregroundStyle(PilotColor.ink)
                    .padding(.horizontal, PilotSpacing.large)
                    .frame(height: 38)
                    .bubble(Capsule())
            }
            .buttonStyle(PressableButtonStyle())
            .padding(.horizontal, PilotSpacing.screen)
        }
        .sensoryFeedback(.selection, trigger: state.completed)
    }

    private var waitCard: some View {
        VStack(spacing: PilotSpacing.extraSmall) {
            Label {
                Text(wait == .long
                     ? LocalizedStringKey("Worth the wait! Mila is checking every store for today’s lowest price.")
                     : LocalizedStringKey("Almost there. A few stores are slow to answer."))
            } icon: {
                Image(systemName: "hourglass").foregroundStyle(PilotColor.skyDeep)
            }
            .font(PilotFont.callout).foregroundStyle(PilotColor.ink)
            Text("\(state.completed) of \(stores.count) stores checked")
                .font(PilotFont.caption).foregroundStyle(PilotColor.muted)
                .contentTransition(.numericText())
        }
        .multilineTextAlignment(.center)
        .padding(.horizontal, PilotSpacing.large)
        .padding(.vertical, PilotSpacing.medium)
        .frame(maxWidth: 360)
        .background(.white, in: RoundedRectangle(cornerRadius: PilotRadius.medium, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: PilotRadius.medium, style: .continuous).strokeBorder(PilotColor.searchBorder, lineWidth: 2))
    }

    private var results: some View {
        VStack(alignment: .leading, spacing: PilotSpacing.extraLarge) {
            resultsHeader
            if state.showingCached {
                Label("Showing saved prices. Live prices couldn’t load.", systemImage: "clock.arrow.circlepath")
                    .font(PilotFont.caption).foregroundStyle(PilotColor.ink)
                    .padding(PilotSpacing.medium).frame(maxWidth: .infinity, alignment: .leading)
                    .cardStyle(radius: PilotRadius.small)
            }
            if let lowest = lowestOffer, let price = lowest.displayPrice {
                Button { selectedOffer = lowest } label: {
                    LowestPriceCard(offer: lowest, price: price, saving: potentialSaving)
                }
                .buttonStyle(PressableButtonStyle())
                .appearAnimation(index: 0)
            }
            if !state.offers.isEmpty {
                VStack(alignment: .leading, spacing: PilotSpacing.medium) {
                    HStack {
                        sectionTitle(resultsTitle)
                        Spacer()
                        Picker("Sort by price", selection: $priceOrder) {
                            ForEach(PriceOrder.allCases, id: \.self) { item in Text(LocalizedStringKey(item.rawValue)).tag(item) }
                        }
                        .pickerStyle(.segmented).fixedSize()
                    }
                    LazyVStack(spacing: PilotSpacing.small + 2) {
                        ForEach(Array(orderedOffers.enumerated()), id: \.element.id) { index, offer in
                            Button { selectedOffer = offer } label: {
                                OfferRow(offer: offer, isLowest: offer.id == lowestOffer?.id, difference: difference(for: offer))
                            }
                            .buttonStyle(PressableButtonStyle())
                            .appearAnimation(index: index + 1)
                        }
                    }
                    .smoothAnimation(value: priceOrder)
                }
            } else {
                ContentUnavailableView {
                    Label("No deals found", systemImage: "magnifyingglass")
                } description: {
                    Text("Try a more specific name or another category.")
                } actions: {
                    Button("Change search") { screen = .home; searchFocused = true }
                        .buttonStyle(PrimaryButtonStyle())
                        .frame(width: 220)
                }
                .padding(.top, PilotSpacing.extraLarge)
                .appearAnimation()
            }
            if let date = state.lastUpdated {
                Text("Updated \(date.formatted(date: .omitted, time: .shortened))")
                    .font(PilotFont.caption).foregroundStyle(PilotColor.muted)
                    .frame(maxWidth: .infinity)
            }
        }
    }

    private var resultsHeader: some View {
        HStack(spacing: PilotSpacing.small) {
            Button { cancelSearch() } label: {
                Image(systemName: "chevron.left").font(PilotFont.headline)
                    .frame(width: PilotSize.control, height: PilotSize.control)
                    .bubble(Circle())
            }
            .buttonStyle(PressableButtonStyle())
            .accessibilityLabel("Back")
            Button { screen = .home; expanded = true } label: {
                HStack(spacing: PilotSpacing.small) {
                    Text(term).foregroundStyle(PilotColor.ink).lineLimit(1)
                    Text(category.name).foregroundStyle(PilotColor.muted).lineLimit(1)
                }
                .font(PilotFont.callout)
                .padding(.horizontal, PilotSpacing.large)
                .frame(maxWidth: .infinity, alignment: .leading)
                .frame(height: PilotSize.control)
                .bubble(Capsule())
            }
            .buttonStyle(PressableButtonStyle())
            .accessibilityLabel("Edit search \(term)")
            Button { startSearch() } label: {
                Image(systemName: "arrow.clockwise").font(PilotFont.headline)
                    .frame(width: PilotSize.control, height: PilotSize.control)
                    .bubble(Circle())
            }
            .buttonStyle(PressableButtonStyle())
            .accessibilityLabel("Search again")
        }
        .foregroundStyle(PilotColor.ink)
    }

    private func sectionTitle(_ text: LocalizedStringKey) -> some View {
        Text(text).font(PilotFont.headline).foregroundStyle(PilotColor.ink)
    }

    private var resultsTitle: LocalizedStringKey {
        let storeTotal = Set(state.offers.map(\.retailer)).count
        if state.offers.count > storeTotal { return "\(state.offers.count) results · \(storeTotal) stores" }
        return storeTotal == 1 ? "1 store" : "\(storeTotal) stores"
    }

    private var lowestOffer: LaptopOffer? {
        state.offers.first { $0.displayPrice != nil && $0.stock != .outOfStock }
    }

    private var potentialSaving: Decimal? {
        guard category == .laptops, !state.showingCached,
              let cheapest = lowestOffer, let low = cheapest.displayPrice else { return nil }
        let comparable = state.offers.filter {
            $0.stock != .outOfStock && Matching.equivalent($0, cheapest)
        }.compactMap(\.displayPrice)
        guard let high = comparable.max(), high > low else { return nil }
        return high - low
    }

    private var orderedOffers: [LaptopOffer] {
        priceOrder == .lowToHigh ? state.offers : SearchState.sorted(state.offers, order: .highToLow)
    }

    private func difference(for offer: LaptopOffer) -> Decimal? {
        guard let lowest = lowestOffer, offer.id != lowest.id,
              let low = lowest.displayPrice, let price = offer.displayPrice, price > low else { return nil }
        return price - low
    }

    private func askForReview() {
        guard ReviewPrompt.shouldAsk() else { return }
        Task {
            try? await Task.sleep(for: .milliseconds(400))
            guard screen == .home, savings.prompt == nil, selectedOffer == nil, !showingAbout else { return }
            showingReview = true
        }
    }

    private func finishReview() {
        if reviewRated {
            ReviewPrompt.markRated()
            reviewRated = false
            requestReview()
        } else {
            ReviewPrompt.remindLater()
        }
    }

    private func cancelSearch() {
        searchTask?.cancel()
        screen = .home
    }

    private func startSearch() {
        guard !term.isEmpty else { return }
        searchTask?.cancel()
        state.prepare(for: stores)
        screen = .results
        let term = self.term, selectedCategory = category, retailers = stores
        searchTask = Task {
            await state.search(term, category: selectedCategory, retailers: retailers, context: context)
        }
    }
}
