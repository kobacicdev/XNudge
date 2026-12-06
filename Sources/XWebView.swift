import SwiftUI
import WebKit

struct XWebView: NSViewRepresentable {
    let onWebViewCreated: (WKWebView) -> Void
    let onHoverChange: (Bool) -> Void

    func makeNSView(context: Context) -> TrackingWebView {
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .default()
        // タイムライン上の動画・GIFが自動再生されるとCPU/GPU負荷が高くかくつきの原因になるため、ユーザー操作なしでは再生しないようにする
        config.mediaTypesRequiringUserActionForPlayback = .all
        let prefs = WKWebpagePreferences()
        prefs.allowsContentJavaScript = true
        config.defaultWebpagePreferences = prefs
        config.userContentController.addUserScript(WKUserScript(
            source: initNavJS,
            injectionTime: .atDocumentEnd,
            forMainFrameOnly: true
        ))

        let webView = TrackingWebView(frame: .zero, configuration: config)
        webView.onHoverChange = onHoverChange
        webView.load(URLRequest(url: URL(string: "https://x.com")!))

        DispatchQueue.main.async { onWebViewCreated(webView) }
        return webView
    }

    func updateNSView(_ nsView: TrackingWebView, context: Context) {}
}
