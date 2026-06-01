// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "XBar",
    platforms: [.macOS(.v13)],
    targets: [
        .executableTarget(
            name: "XBar",
            path: "Sources"
        )
    ]
)
