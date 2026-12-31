// swift-tools-version: 6.4

import PackageDescription

let package = Package(
    name: "compiler-symbol-graph",
    platforms: [
        .macOS(.v27),
        .iOS(.v27),
        .tvOS(.v27),
        .watchOS(.v27),
        .visionOS(.v27),
    ],
    products: [
        .library(name: "Compiler Symbol Graph", targets: ["Compiler Symbol Graph"]),
        .library(name: "Compiler Symbol Graph Usage", targets: ["Compiler Symbol Graph Usage"]),
    ],
    traits: [
        .trait(
            name: "Usage",
            description: "Compiler Symbol Graph Usage: which public names of a symbol graph other source texts use, read with swift-syntax."
        )
    ],
    dependencies: [
        .package(url: "https://github.com/rule-codes/compiler", branch: "main"),
        .package(url: "https://github.com/rule-codes/json", branch: "main"),
        .package(url: "https://github.com/rule-codes/path", branch: "main"),
        .package(url: "https://github.com/rule-codes/text", branch: "main"),
        .package(url: "https://github.com/rule-codes/product", branch: "main", traits: ["Macro"]),
        .package(url: "https://github.com/swiftlang/swift-syntax.git", "604.0.0"..<"605.0.0"),
    ],
    targets: [
        .target(
            name: "Compiler Symbol Graph",
            dependencies: [
                .product(name: "Compiler", package: "compiler"),
                .product(name: "JSON", package: "json"),
                .product(name: "Path", package: "path"),
                .product(name: "Text", package: "text"),
                .product(name: "Product Macro", package: "product"),
            ],
            path: "Sources/Compiler Symbol Graph"
        ),
        .target(
            name: "Compiler Symbol Graph Usage",
            dependencies: [
                .target(name: "Compiler Symbol Graph"),
                .product(name: "Compiler", package: "compiler", condition: .when(traits: ["Usage"])),
                .product(name: "SwiftParser", package: "swift-syntax", condition: .when(traits: ["Usage"])),
                .product(name: "SwiftSyntax", package: "swift-syntax", condition: .when(traits: ["Usage"])),
            ],
            path: "Sources/Compiler Symbol Graph Usage"
        ),
        .testTarget(
            name: "Compiler Symbol Graph Tests",
            dependencies: [
                .target(name: "Compiler Symbol Graph"),
                .product(name: "Compiler", package: "compiler"),
                .product(name: "Path", package: "path"),
                .product(name: "Text", package: "text"),
            ],
            path: "Tests/Compiler Symbol Graph Tests"
        ),
        .testTarget(
            name: "Compiler Symbol Graph Usage Tests",
            dependencies: [
                .target(name: "Compiler Symbol Graph Usage"),
                .target(name: "Compiler Symbol Graph"),
                .product(name: "Compiler", package: "compiler"),
            ],
            path: "Tests/Compiler Symbol Graph Usage Tests"
        ),
    ],
    swiftLanguageModes: [.v6]
)

for target in package.targets where ![.system, .binary, .plugin, .macro].contains(target.type) {
    target.swiftSettings =
        (target.swiftSettings ?? []) + [
            .strictMemorySafety(),
            .enableUpcomingFeature("ExistentialAny"),
            .enableUpcomingFeature("InternalImportsByDefault"),
            .enableUpcomingFeature("MemberImportVisibility"),
            .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
            .enableUpcomingFeature("InferIsolatedConformances"),
            .enableExperimentalFeature("Lifetimes"),
            .treatAllWarnings(as: .error),
        ]
}
