import Foundation
import PostHog

enum Analytics {
    private static let apiKeyName = "PostHogApiKey"
    private static let hostName = "PostHogHost"
    private static let defaultHost = "https://eu.i.posthog.com"

    static func start() {
        guard let key = setting(apiKeyName), !key.isEmpty else { return }
        let configuration = PostHogConfig(apiKey: key, host: setting(hostName) ?? defaultHost)
        configuration.captureScreenViews = false
        configuration.personProfiles = .never
        configuration.surveys = true
        PostHogSDK.shared.setup(configuration)
    }

    static func track(_ event: String, _ properties: [String: Any] = [:]) {
        PostHogSDK.shared.capture(event, properties: properties)
    }

    private static func setting(_ name: String) -> String? {
        Bundle.main.object(forInfoDictionaryKey: name) as? String
    }
}
