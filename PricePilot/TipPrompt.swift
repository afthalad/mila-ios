import Foundation

enum TipPrompt {
    private static let seenKey = "mila.tips.whatsNew.seen"

    static func seen(in defaults: UserDefaults = .standard) -> Bool {
        defaults.bool(forKey: seenKey)
    }

    static func markSeen(in defaults: UserDefaults = .standard) {
        defaults.set(true, forKey: seenKey)
    }
}
