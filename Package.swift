// swift-tools-version: 6.2
import PackageDescription

// Xcode's SWIFT_APPROACHABLE_CONCURRENCY features not already on in Swift 6 mode.
let approachableConcurrency: [SwiftSetting] = [
    .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
    .enableUpcomingFeature("InferIsolatedConformances")
]

let package = Package(
    name: "Undertone",
    platforms: [.macOS(.v26)],
    products: [
        .executable(name: "Undertone", targets: ["Undertone"]),
        // The renderer, for other apps: recipes in, CGImages out. Foundation, CoreGraphics and Metal only.
        .library(name: "UndertoneKit", targets: ["UndertoneKit"])
    ],
    dependencies: [
        // The family's shared package.
        .package(url: "https://github.com/dmccullum/DMKit.git", from: "1.1.0")
    ],
    targets: [
        .target(name: "UndertoneKit", swiftSettings: approachableConcurrency),
        .executableTarget(
            name: "Undertone",
            dependencies: ["UndertoneKit", .product(name: "DMKit", package: "DMKit"),
                           .product(name: "DMUpdates", package: "DMKit")],
            swiftSettings: [.defaultIsolation(MainActor.self)] + approachableConcurrency
        ),
        .testTarget(name: "UndertoneKitTests", dependencies: ["UndertoneKit"], swiftSettings: approachableConcurrency),
        .testTarget(name: "UndertoneTests", dependencies: ["Undertone", "UndertoneKit"], swiftSettings: approachableConcurrency)
    ],
    swiftLanguageModes: [.v6]
)
