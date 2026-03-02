// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "AutoScreenshot",
    platforms: [.macOS(.v13)],
    products: [
        .executable(name: "AutoScreenshot", targets: ["AutoScreenshot"])
    ],
    targets: [
        .executableTarget(
            name: "AutoScreenshot",
            resources: [.copy("Resources/AppIcon.icns")],
            swiftSettings: [.enableExperimentalFeature("StrictConcurrency")]
        )
    ]
)
