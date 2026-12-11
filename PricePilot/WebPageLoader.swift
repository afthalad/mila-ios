import Foundation
import WebKit

@MainActor final class WebPageLoader: NSObject, WKNavigationDelegate {
    static let shared = WebPageLoader()
    private var webView: WKWebView?
    private var continuation: CheckedContinuation<String, Error>?
    private var readySelector = ""
    private var timeout: Task<Void, Never>?
    private var queue: Task<Void, Never>?
    private var blockedResources: WKContentRuleList?
    private static let blockingRules = #"[{"trigger":{"url-filter":".*","resource-type":["image","media","font"]},"action":{"type":"block"}}]"#

    // One web view at a time, so stores that need a browser take turns instead of failing.
    func html(at url: URL, waitingFor selector: String) async throws -> String {
        let previous = queue
        let load = Task { () -> Result<String, Error> in
            _ = await previous?.value
            do {
                return .success(try await withCheckedThrowingContinuation { continuation in
                    Task { await start(url: url, selector: selector, continuation: continuation) }
                })
            } catch {
                return .failure(error)
            }
        }
        queue = Task { _ = await load.value }
        return try await load.value.get()
    }

    private func start(url: URL, selector: String, continuation: CheckedContinuation<String, Error>) async {
        let configuration = WKWebViewConfiguration()
        configuration.websiteDataStore = .nonPersistent()
        if blockedResources == nil {
            blockedResources = try? await WKContentRuleListStore.default().compileContentRuleList(
                forIdentifier: "pricepilot.blocked", encodedContentRuleList: Self.blockingRules)
        }
        if let blockedResources { configuration.userContentController.add(blockedResources) }
        let webView = WKWebView(frame: CGRect(x: 0, y: 0, width: 414, height: 896), configuration: configuration)
        webView.navigationDelegate = self
        self.webView = webView
        self.continuation = continuation
        self.readySelector = selector
        webView.load(URLRequest(url: url, timeoutInterval: 25))
        timeout = Task { [weak self] in
            try? await Task.sleep(for: .seconds(30))
            self?.finish(.failure(SearchFailure.emptyPage))
        }
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        Task { @MainActor in
            // Both marketplaces render their search cards after navigation completes.
            let escaped = readySelector.replacingOccurrences(of: "'", with: "\\'")
            let script = "document.querySelectorAll('\(escaped)').length"
            for _ in 0..<40 {
                guard continuation != nil else { return }
                if let count = try? await webView.evaluateJavaScript(script) as? Int, count > 0 { break }
                try? await Task.sleep(for: .milliseconds(250))
            }
            guard continuation != nil else { return }
            let value = try? await webView.evaluateJavaScript("document.documentElement.outerHTML")
            finish(.success(value as? String ?? ""))
        }
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) { finish(.failure(error)) }
    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) { finish(.failure(error)) }

    private func finish(_ result: Result<String, Error>) {
        guard let continuation else { return }
        self.continuation = nil
        timeout?.cancel()
        timeout = nil
        webView?.stopLoading()
        webView = nil
        continuation.resume(with: result)
    }
}
