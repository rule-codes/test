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
        .library(
            name: "Test",
            targets: ["Test"]
        ),
        .library(
            name: "Test Standard Library Integration",
            targets: ["Test Standard Library Integration"]
        ),
        .library(
            name: "Test Benchmark",
            targets: ["Test Benchmark"]
        ),
        .library(name: "Test Apple", targets: ["Test Apple"]),
    ],
    traits: [
        .trait(
            name: "Benchmark",
            description: "Test Benchmark: Test.Benchmark.Modifier and the measurement bridge over swift-benchmark."
        ),
        .trait(
            name: "Text",
            description: "Test Apple: the adapter to Apple's Testing, which reads source coordinates through Text."
        ),
    ],
    dependencies: [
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
            url: "https://github.com/rule-codes/byte",
            branch: "main"
        ),
        .package(url: "https://github.com/rule-codes/carrier", branch: "main"),
        .package(url: "https://github.com/rule-codes/difference", branch: "main"),
        .package(url: "https://github.com/rule-codes/snapshot", branch: "main"),
        .package(url: "https://github.com/rule-codes/text", branch: "main", traits: ["Byte"]),
        .package(url: "https://github.com/rule-codes/ietf-rfc-6838", branch: "main"),
        .package(url: "https://github.com/rule-codes/time", branch: "main"),
    ],
    targets: [
        .target(
            name: "Test",
            dependencies: [
                .product(name: "Tagged", package: "tagged"),
                .product(name: "Time", package: "time"),
                .product(name: "Source", package: "source"),
                .product(name: "Source Standard Library Integration", package: "source"),
                .product(name: "Sample", package: "sample"),
                .product(name: "Numeric", package: "numeric"),
                .product(name: "Async Callback", package: "async"),
                .product(
                    name: "Sequence",
                    package: "sequence"
                ),
                .product(name: "Byte", package: "byte"),
                .product(name: "Carrier", package: "carrier"),
                .product(name: "Cardinal", package: "cardinal"),
                .product(name: "Difference", package: "difference"),
                .product(name: "Snapshot", package: "snapshot"),
                .product(name: "IETF RFC 6838", package: "ietf-rfc-6838"),
            ]
        ),
        .target(
            name: "Test Standard Library Integration",
            dependencies: [.target(name: "Test")]
        ),
        .testTarget(
            name: "Test Tests",
            dependencies: [
                .target(name: "Test"),
                .product(name: "Byte", package: "byte"),
                .product(name: "Async Callback", package: "async"),
                .product(name: "Sequence", package: "sequence"),
                .product(name: "Source", package: "source"),
                .product(name: "Tagged", package: "tagged"),
                .product(name: "Text", package: "text"),
                .product(name: "Sample", package: "sample"),
                .product(name: "Snapshot", package: "snapshot"),
                .product(name: "IETF RFC 6838", package: "ietf-rfc-6838"),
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
                .product(name: "Benchmark", package: "benchmark", condition: .when(traits: ["Benchmark"])),
                .product(name: "Source", package: "source", condition: .when(traits: ["Benchmark"])),
            ]
        ),
        .target(
            name: "Test Apple",
            dependencies: [
                .target(name: "Test"),
                .product(name: "Source", package: "source", condition: .when(traits: ["Text"])),
                .product(name: "Text", package: "text", condition: .when(traits: ["Text"])),
                .product(name: "Tagged", package: "tagged", condition: .when(traits: ["Text"])),
                .product(name: "Byte", package: "byte", condition: .when(traits: ["Text"])),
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
