// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "mouseclicker",
    platforms: [.macOS(.v13)],
    targets: [
        .executableTarget(name: "mouseclicker")
    ]
)
