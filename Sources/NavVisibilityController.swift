import SwiftUI
import WebKit

/// ナビ(header/sidebar)の表示状態と、ホバーに連動した遅延表示・自動非表示を管理する
final class NavVisibilityController: ObservableObject {
    @Published private(set) var isNavVisible = false
    weak var webView: WKWebView?

    private var showDelayTimer: Timer?
    private var autoHideTimer: Timer?

    func hoverChanged(_ hovering: Bool) {
        cancelTimers()
        if hovering {
            scheduleShow()
        } else {
            hide()
        }
    }

    private func scheduleShow() {
        guard !isNavVisible else { return }
        // カーソルが端をかすめただけで表示されないよう、一定時間ホバーが続いた場合のみ表示する
        showDelayTimer = Timer.scheduledTimer(withTimeInterval: Metrics.navShowDelay, repeats: false) { [weak self] _ in
            self?.show()
        }
    }

    private func show() {
        isNavVisible = true
        webView?.evaluateJavaScript(showNavJS, completionHandler: nil)
        autoHideTimer = Timer.scheduledTimer(withTimeInterval: Metrics.navAutoHideDelay, repeats: false) { [weak self] _ in
            self?.hide()
        }
    }

    private func hide() {
        guard isNavVisible else { return }
        isNavVisible = false
        webView?.evaluateJavaScript(hideNavJS, completionHandler: nil)
    }

    private func cancelTimers() {
        showDelayTimer?.invalidate()
        showDelayTimer = nil
        autoHideTimer?.invalidate()
        autoHideTimer = nil
    }
}
