import AppKit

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
