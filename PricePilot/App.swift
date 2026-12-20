import SwiftUI
import SwiftData

@main
struct PricePilotApp: App {
    @AppStorage(AppLanguage.storageKey) private var language = AppLanguage.english.rawValue
    @State private var network = NetworkMonitor()

    init() {
        URLCache.shared = URLCache(memoryCapacity: 40_000_000, diskCapacity: 200_000_000)
        Analytics.start()
    }

    var body: some Scene {
        WindowGroup {
            SearchView()
                .overlay { OfflineGate(monitor: network) }
                .font(PilotFont.body)
                .environment(\.locale, (AppLanguage(rawValue: language) ?? .english).locale)
        }
        .modelContainer(for: [SearchRecord.self, OfferCache.self])
    }
}
