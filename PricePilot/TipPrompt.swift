import Foundation

enum TipPrompt {
    private static let seenKey = "mila.tip.seen"
    private static let categorySeenKey = "mila.tip.categories.seen"

    static func seen(in defaults: UserDefaults = .standard) -> Bool {
        defaults.bool(forKey: seenKey)
    }

    static func markSeen(in defaults: UserDefaults = .standard) {
        defaults.set(true, forKey: seenKey)
    }

    static func categoriesSeen(in defaults: UserDefaults = .standard) -> Bool {
        defaults.bool(forKey: categorySeenKey)
    }

    static func markCategoriesSeen(in defaults: UserDefaults = .standard) {
        defaults.set(true, forKey: categorySeenKey)
    }
}
