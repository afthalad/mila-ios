import Foundation
import PostHog

enum Analytics {
    private static let defaultHost = "us.i.posthog.com"
    private static var enabled = false

    static func start() {
        guard let key = setting("PostHogApiKey"), !key.isEmpty else { return }
        let host = setting("PostHogHost").flatMap { $0.isEmpty ? nil : $0 } ?? defaultHost
        let configuration = PostHogConfig(apiKey: key, host: "https://\(host)")
        configuration.captureScreenViews = false
        configuration.surveys = false
        configuration.personProfiles = .never
        PostHogSDK.shared.setup(configuration)
        enabled = true
    }

    static func track(_ event: String, _ properties: [String: Any] = [:]) {
        guard enabled else { return }
        PostHogSDK.shared.capture(event, properties: properties)
    }

    private static func setting(_ name: String) -> String? {
        Bundle.main.object(forInfoDictionaryKey: name) as? String
    }
}
