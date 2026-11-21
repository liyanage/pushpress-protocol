// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "PushPress",
    platforms: [.macOS(.v13)],
    products: [
        .library(name: "PushPress", targets: ["PushPress"]),
        .executable(name: "pushpress", targets: ["PushPressCLI"]),
    ],
    targets: [
        .target(name: "PushPress", resources: [.copy("Queries")]),
        .executableTarget(name: "PushPressCLI", dependencies: ["PushPress"]),
        .testTarget(name: "PushPressCLITests", dependencies: ["PushPressCLI"]),
        .testTarget(name: "PushPressTests", dependencies: ["PushPress"], resources: [.copy("Fixtures")]),
    ]
)
