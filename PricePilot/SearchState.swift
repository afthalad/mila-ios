import SwiftUI
import SwiftData

private struct StoreResult: Sendable {
    var retailer: Retailer
    var offers: [LaptopOffer]
    var error: String?
}

enum PriceOrder: String, CaseIterable {
    case lowToHigh = "Lowest"
    case highToLow = "Highest"
}

@MainActor final class SearchState: ObservableObject {
    static let noMatchMessage = "No matching products found"
    private var searchID = UUID()
    @Published var offers: [LaptopOffer] = []
    @Published var statuses: [StoreStatus] = []
    @Published var pending: [Retailer] = []
    @Published var completed = 0
    @Published var searching = false
    @Published var showingCached = false
    @Published var lastUpdated: Date?

    func prepare(for retailers: [Retailer]) {
        offers = []
        statuses = []
        completed = 0
        pending = retailers
        searching = true
        showingCached = false
        lastUpdated = nil
    }

    func search(_ query: String, category: ProductCategory, retailers: [Retailer], context: ModelContext) async {
        let term = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !term.isEmpty, !retailers.isEmpty, !Task.isCancelled else { return }
        let currentID = UUID()
        searchID = currentID
        prepare(for: retailers)
        defer { if searchID == currentID { searching = false } }
        let key = category.rawValue + ":" + term.lowercased() + ":" + retailers.map(\.rawValue).sorted().joined(separator: ",")
        context.insert(SearchRecord(query: term))
        try? context.save()

        let perStore = category == .all ? 3 : 1
        await withTaskGroup(of: StoreResult.self) { group in
            for retailer in retailers {
                group.addTask {
                    do { return StoreResult(retailer: retailer, offers: try await RetailerSearch(retailer: retailer).search(term, category: category, limit: perStore)) }
                    catch { return StoreResult(retailer: retailer, offers: [], error: error.localizedDescription) }
                }
            }
            for await result in group {
                guard !Task.isCancelled, searchID == currentID else { group.cancelAll(); break }
                pending.removeAll { $0 == result.retailer }
                completed += 1
                if let error = result.error {
                    statuses.append(StoreStatus(retailer: result.retailer, message: error))
                } else if result.offers.isEmpty {
                    statuses.append(StoreStatus(retailer: result.retailer, message: Self.noMatchMessage))
                }
                if !result.offers.isEmpty {
                    offers = Self.sorted(offers + result.offers)
                }
                lastUpdated = .now
            }
        }
        if Task.isCancelled || searchID != currentID { return }
        let descriptor = FetchDescriptor<OfferCache>(predicate: #Predicate { $0.key == key })
        if !offers.isEmpty {
            guard let data = try? JSONEncoder().encode(offers) else { return }
            if let prior = try? context.fetch(descriptor).first {
                prior.json = data
                prior.date = .now
            } else { context.insert(OfferCache(key: key, json: data)) }
            try? context.save()
        } else if statuses.contains(where: { $0.message != Self.noMatchMessage }),
                  let cache = try? context.fetch(descriptor).first,
                  let old = try? JSONDecoder().decode([LaptopOffer].self, from: cache.json) {
            offers = Self.sorted(retailers.compactMap { retailer in
                Matching.ranked(old.filter { $0.retailer == retailer }, query: term).first
            })
            lastUpdated = cache.date
            showingCached = true
        }
    }

    static func sorted(_ offers: [LaptopOffer], order: PriceOrder = .lowToHigh) -> [LaptopOffer] {
        offers.sorted {
            let firstOut = $0.stock == .outOfStock, secondOut = $1.stock == .outOfStock
            if firstOut != secondOut { return secondOut }
            switch ($0.displayPrice, $1.displayPrice) {
            case let (a?, b?) where a != b: return order == .lowToHigh ? a < b : a > b
            case (.some, .none): return true
            case (.none, .some): return false
            default: return $0.retailer.rawValue < $1.retailer.rawValue
            }
        }
    }
}
