// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "Neoshare-macOS",
    platforms: [
        .macOS(.v12)
    ],
    products: [
        .executable(name: "NeoShare", targets: ["NeoShare"])
    ],
    dependencies: [
        // WebRTC - when integrated, use swift-webrtc wrapper
        // .package(url: "https://github.com/stasel/WebRTC.git", branch: "master"),
    ],
    targets: [
        .executableTarget(
            name: "NeoShare",
            dependencies: [],
            path: "Sources/NeoShare",
            resources: [
                .process("Resources")
            ],
            swiftSettings: [
                .unsafeFlags(["-suppress-warnings"], .when(configuration: .release))
            ]
        )
    ]
)
