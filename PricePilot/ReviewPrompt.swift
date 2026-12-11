import Foundation

enum ReviewPrompt {
    static let searchesBeforeAsking = 3
    static let waitAfterNotNow: TimeInterval = 14 * 24 * 60 * 60

    private static let searchesKey = "mila.review.searches"
    private static let askedKey = "mila.review.asked"
    private static let ratedKey = "mila.review.rated"

    static func searches(in defaults: UserDefaults = .standard) -> Int {
        defaults.integer(forKey: searchesKey)
    }

    static func rated(in defaults: UserDefaults = .standard) -> Bool {
        defaults.bool(forKey: ratedKey)
    }

    static func recordSearch(in defaults: UserDefaults = .standard) {
        defaults.set(searches(in: defaults) + 1, forKey: searchesKey)
    }

    static func shouldAsk(now: Date = .now, in defaults: UserDefaults = .standard) -> Bool {
        guard !rated(in: defaults), searches(in: defaults) >= searchesBeforeAsking else { return false }
        guard let asked = defaults.object(forKey: askedKey) as? Date else { return true }
        return now.timeIntervalSince(asked) >= waitAfterNotNow
    }

    static func remindLater(now: Date = .now, in defaults: UserDefaults = .standard) {
        defaults.set(now, forKey: askedKey)
    }

    static func markRated(in defaults: UserDefaults = .standard) {
        defaults.set(true, forKey: ratedKey)
    }
}
