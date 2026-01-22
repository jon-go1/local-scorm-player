// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "LocalSCORMPlayer",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .executable(name: "LocalSCORMPlayer", targets: ["LocalSCORMPlayerApp"])
    ],
    dependencies: [
        .package(url: "https://github.com/weichsel/ZIPFoundation.git", from: "0.9.0")
    ],
    targets: [
        // Main app target
        .executableTarget(
            name: "LocalSCORMPlayerApp",
            dependencies: ["LocalSCORMPlayerCore"],
            path: "LocalSCORMPlayer/App"
        ),
        // Core library for testing
        .target(
            name: "LocalSCORMPlayerCore",
            dependencies: ["ZIPFoundation"],
            path: "LocalSCORMPlayer",
            exclude: ["App"],
            resources: [
                .copy("Resources/scorm-api-12.js"),
                .copy("Resources/scorm-api-2004.js")
            ]
        ),
        // Tests
        .testTarget(
            name: "LocalSCORMPlayerTests",
            dependencies: ["LocalSCORMPlayerCore"],
            path: "LocalSCORMPlayerTests"
        )
    ]
)
