import AppKit
import WebKit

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
