import SwiftUI
import WebKit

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
