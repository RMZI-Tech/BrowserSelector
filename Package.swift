// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "BrowserSelector",
    platforms: [.macOS(.v14)],
    targets: [
        .executableTarget(
            name: "BrowserSelector",
            path: "Sources/BrowserSelector"
        )
    ]
)
