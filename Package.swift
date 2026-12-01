// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "AkkuDashboard",
    platforms: [.macOS(.v14)],
    targets: [
        .executableTarget(name: "AkkuDashboard", path: "Sources/AkkuDashboard")
    ]
)
