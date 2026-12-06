import AppKit
import SwiftUI
import WebKit

enum Metrics {
    static let popoverSize = NSSize(width: 420, height: 650)

    /// 左端のホバー検知ゾーンの幅 (pt)
    static let hoverZoneWidth: CGFloat = 40
    /// 戻るボタンをホバー検知ゾーンと重ならないよう右へ押し出す余白 (px)
    static let backButtonMargin = Int(hoverZoneWidth) + 4

    /// ホバーが続いてからナビを表示するまでの待ち時間 (秒)
    static let navShowDelay: TimeInterval = 0.4
    /// ナビ表示から自動で隠すまでの時間 (秒)
    static let navAutoHideDelay: TimeInterval = 2.0
}

class AppDelegate: NSObject, NSApplicationDelegate {
    var statusItem: NSStatusItem?
    var popover: NSPopover?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)

        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let button = statusItem?.button {
            button.image = NSImage(systemSymbolName: "bird.fill", accessibilityDescription: "X")
            button.action = #selector(togglePopover)
            button.target = self
        }

        let popover = NSPopover()
        popover.contentSize = Metrics.popoverSize
        popover.behavior = .transient
        popover.contentViewController = NSHostingController(rootView: XTimelineView())
        self.popover = popover
    }

    @objc func togglePopover() {
        guard let button = statusItem?.button, let popover else { return }
        if popover.isShown {
            popover.performClose(nil)
        } else {
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
            popover.contentViewController?.view.window?.makeKey()
        }
    }
}

class TrackingWebView: WKWebView {
    var onHoverChange: ((Bool) -> Void)?
    private var isInLeftZone = false

    override func updateTrackingAreas() {
        trackingAreas.forEach { removeTrackingArea($0) }
        addTrackingArea(NSTrackingArea(
            rect: .zero,
            options: [.mouseMoved, .mouseEnteredAndExited, .activeInActiveApp, .inVisibleRect],
            owner: self,
            userInfo: nil
        ))
    }

    override func mouseMoved(with event: NSEvent) {
        let x = convert(event.locationInWindow, from: nil).x
        let inLeft = x < Metrics.hoverZoneWidth
        if inLeft != isInLeftZone {
            isInLeftZone = inLeft
            onHoverChange?(inLeft)
        }
        super.mouseMoved(with: event)
    }

    override func mouseExited(with event: NSEvent) {
        if isInLeftZone { isInLeftZone = false; onHoverChange?(false) }
        super.mouseExited(with: event)
    }
}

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

struct XTimelineView: View {
    @StateObject private var navController = NavVisibilityController()

    var body: some View {
        ZStack(alignment: .topLeading) {
            XWebView(
                onWebViewCreated: { navController.webView = $0 },
                onHoverChange: navController.hoverChanged
            )

            Text("𝕏")
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: 32, height: 32)
                .background(Circle().fill(.black))
                .padding(10)
                .opacity(navController.isNavVisible ? 0 : 0.85)
                .animation(.easeInOut(duration: 0.25), value: navController.isNavVisible)
                .allowsHitTesting(false)
        }
        .frame(width: Metrics.popoverSize.width, height: Metrics.popoverSize.height)
    }
}

// MARK: - Injected JavaScript

private enum NavSelector {
    static let header = #"header[role="banner"]"#
    static let sidebar = #"[data-testid="sidebarColumn"]"#
}

private let findNavElementsJS = """
var header = document.querySelector('\(NavSelector.header)');
var sidebar = document.querySelector('\(NavSelector.sidebar)');
"""

// 初期表示時のhideNav()とhideNavJSで共通の非表示処理
private let hideNavStatementsJS = """
\(findNavElementsJS)
if (header) {
    header.style.opacity = '0';
    header.style.transform = 'translateX(-12px)';
    header.style.pointerEvents = 'none';
    setTimeout(function() { header.style.display = 'none'; }, 260);
}
if (sidebar) {
    sidebar.style.opacity = '0';
    sidebar.style.pointerEvents = 'none';
    setTimeout(function() { sidebar.style.display = 'none'; }, 260);
}
"""

private let initNavJS = """
(function() {
    if (document.getElementById('xbar-style')) return;
    var s = document.createElement('style');
    s.id = 'xbar-style';
    s.textContent = `
        \(NavSelector.header),
        \(NavSelector.sidebar) {
            transition: opacity 0.25s ease, transform 0.25s ease !important;
        }
        /* 戻るボタンが画面端の表示・ホバー検知ゾーンと重ならないよう、隣接するタイトルごと右へ押し出す */
        [data-testid="app-bar-back"] {
            margin-left: \(Metrics.backButtonMargin)px !important;
        }
        /* スクロールバーを常時確保して右端UIと重ならないようにする */
        ::-webkit-scrollbar {
            width: 8px !important;
        }
        ::-webkit-scrollbar-track {
            background: rgba(0,0,0,0.04) !important;
        }
        ::-webkit-scrollbar-thumb {
            background: rgba(120, 120, 120, 0.35) !important;
            border-radius: 4px !important;
            min-height: 80px !important;
        }
        ::-webkit-scrollbar-thumb:hover {
            background: rgba(120, 120, 120, 0.65) !important;
        }
        /* プロフィールホバーカードは420px幅のポップオーバーでは表示が崩れ無限拡大するため無効化する */
        [data-testid="HoverCard"] {
            display: none !important;
        }
    `;
    document.head.appendChild(s);

    function hideNav() {
        \(hideNavStatementsJS)
    }

    var attempts = 0;
    var timer = setInterval(function() {
        attempts++;
        if (document.querySelector('\(NavSelector.header)') || attempts > 20) {
            clearInterval(timer);
            hideNav();
        }
    }, 150);
})();
"""

private let showNavJS = """
(function() {
    \(findNavElementsJS)
    if (header) {
        header.style.display = '';
        requestAnimationFrame(function() {
            header.style.opacity = '1';
            header.style.transform = '';
            header.style.pointerEvents = '';
        });
    }
    if (sidebar) {
        sidebar.style.display = '';
        requestAnimationFrame(function() {
            sidebar.style.opacity = '1';
            sidebar.style.pointerEvents = '';
        });
    }
})();
"""

private let hideNavJS = """
(function() {
    \(hideNavStatementsJS)
})();
"""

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

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.run()
