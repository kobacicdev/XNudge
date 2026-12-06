import Foundation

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

let initNavJS = """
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

let showNavJS = """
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

let hideNavJS = """
(function() {
    \(hideNavStatementsJS)
})();
"""
