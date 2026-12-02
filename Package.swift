// swift-tools-version: 6.4

import PackageDescription

let package = Package(
    name: "test",
    platforms: [
        .macOS(.v27),
        .iOS(.v27),
        .tvOS(.v27),
        .watchOS(.v27),
        .visionOS(.v27),
    ],
    products: [
        .library(name: "Issue Reporting", targets: ["Issue Reporting"]),
        .library(name: "Issue Reporting Apple Testing", targets: ["Issue Reporting Apple Testing"]),
        .library(
            name: "Test",
            targets: ["Test"]
        ),
        .library(
            name: "Test Standard Library Integration",
            targets: ["Test Standard Library Integration"]
        ),
        .library(
            name: "Test Apple Foundation Integration",
            targets: ["Test Apple Foundation Integration"]
        ),
        .library(
            name: "Test Benchmark",
            targets: ["Test Benchmark"]
        ),
        .library(name: "Test Apple", targets: ["Test Apple"]),
    ],
    traits: [
        .trait(
            name: "Environment",
            description: "Issue Reporting: issues from library code reach the running test, or standard output"
        ),
        .trait(
            name: "AppleTesting",
            description: "Records reported issues into Apple's Swift Testing",
            enabledTraits: ["Environment"]
        ),
    ],
    dependencies: [
        .package(url: "https://github.com/rule-codes/environment", branch: "main"),
        .package(
            url: "https://github.com/rule-codes/kernel",
            branch: "main",
            traits: [.defaults, .trait(name: "Loader", condition: .when(traits: ["Environment"]))]
        ),
        .package(
            url: "https://github.com/rule-codes/benchmark",
            branch: "main"
        ),
        .package(
            url: "https://github.com/rule-codes/cardinal",
            branch: "main"
        ),
        .package(
            url: "https://github.com/rule-codes/tagged",
            branch: "main"
        ),
        .package(
            url: "https://github.com/rule-codes/source",
            branch: "main"
        ),
        .package(
            url: "https://github.com/rule-codes/async",
            branch: "main"
        ),
        .package(
            url: "https://github.com/rule-codes/sequence",
            branch: "main"
        ),
        .package(
            url: "https://github.com/rule-codes/sample",
            branch: "main"
        ),
        .package(
            url: "https://github.com/rule-codes/numeric",
            branch: "main"
        ),
        .package(
            url: "https://github.com/rule-codes/witness",
            branch: "main"
        ),
        .package(
            url: "https://github.com/rule-codes/byte",
            branch: "main"
        ),
        .package(url: "https://github.com/rule-codes/carrier", branch: "main"),
        .package(url: "https://github.com/rule-codes/text", branch: "main", traits: ["Byte"]),
    ],
    targets: [
        .target(
            name: "Test",
            dependencies: [
                .product(name: "Tagged", package: "tagged"),
                .product(name: "Source", package: "source"),
                .product(name: "Source Standard Library Integration", package: "source"),
                .product(name: "Sample", package: "sample"),
                .product(name: "Numeric", package: "numeric"),
                .product(name: "Async", package: "async"),
                .product(
                    name: "Sequence",
                    package: "sequence"
                ),
                .product(name: "Witness", package: "witness"),
                .product(name: "Byte", package: "byte"),
                .product(name: "Carrier", package: "carrier"),
            ]
        ),
        .target(
            name: "Test Standard Library Integration",
            dependencies: [.target(name: "Test")]
        ),
        .target(
            name: "Test Apple Foundation Integration",
            dependencies: [
                .target(name: "Test"),
                .target(name: "Test Standard Library Integration"),
            ]
        ),
        .testTarget(
            name: "Test Tests",
            dependencies: [
                .target(name: "Test"),
                .product(name: "Byte", package: "byte"),
                .product(name: "Async", package: "async"),
                .product(name: "Sequence", package: "sequence"),
                .product(name: "Source", package: "source"),
                .product(name: "Tagged", package: "tagged"),
                .product(name: "Text", package: "text"),
                .product(name: "Sample", package: "sample"),
            ]
        ),
        .testTarget(
            name: "Test Standard Library Integration Tests",
            dependencies: [
                .target(name: "Test"),
                .target(name: "Test Standard Library Integration"),
            ]
        ),
        .target(
            name: "Test Benchmark",
            dependencies: [
                .target(name: "Test"),
                .product(name: "Benchmark", package: "benchmark"),
                .product(name: "Source", package: "source"),
                .product(name: "Cardinal", package: "cardinal"),
            ]
        ),
        .target(
            name: "Test Apple",
            dependencies: [
                .target(name: "Test"),
                .product(name: "Source", package: "source"),
                .product(name: "Text", package: "text"),
                .product(name: "Tagged", package: "tagged"),
                .product(name: "Cardinal", package: "cardinal"),
                .product(name: "Byte", package: "byte"),
            ]
        ),
        .testTarget(
            name: "Test Apple Tests",
            dependencies: [
                .target(name: "Test Apple"),
                .target(name: "Test"),
                .product(
                    name: "Source",
                    package: "source"
                ),
            ]
        ),
        .target(
            name: "Issue Reporting",
            dependencies: [
                .target(name: "Test"),
                .product(name: "Source", package: "source"),
                .product(name: "Environment", package: "environment", condition: .when(traits: ["Environment"])),
                .product(name: "Loader", package: "kernel", condition: .when(traits: ["Environment"])),
            ]
        ),
        .target(
            name: "Issue Reporting Apple Testing",
            dependencies: [
                .target(name: "Issue Reporting"),
                .target(name: "Test"),
                .target(name: "Test Apple"),
            ]
        ),
        .testTarget(
            name: "Issue Reporting Tests",
            dependencies: [
                .target(name: "Issue Reporting"),
                .target(name: "Issue Reporting Apple Testing"),
                .target(name: "Test"),
                .product(name: "Source", package: "source"),
            ]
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
