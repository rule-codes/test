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
        .library(name: "Test Apple", targets: ["Test Apple"]),
        .library(name: "Test Differential", targets: ["Test Differential"]),
    ],
    traits: [
        .trait(
            name: "Differential",
            description:
                "With Property, Test Differential: inputs from a seed that cross every block boundary, and what OpenSSL's libcrypto and libxcrypt compute, loaded at run time, to compare with."
        ),
        .trait(
            name: "Property",
            description:
                "Test.Property: a test run on many values made from a seed, a failure reported with the seed and the smallest value that still fails; with Text, its adapter to Apple's Testing in Test Apple."
        ),
        .trait(
            name: "Text",
            description: "Test Apple: the adapter to Apple's Testing, which reads source coordinates through Text."
        ),
    ],
    dependencies: [
        .package(url: "https://github.com/rule-codes/arbitrary", branch: "main"),
        .package(url: "https://github.com/rule-codes/random", branch: "main"),
        .package(
            url: "https://github.com/rule-codes/posix",
            branch: "main",
            traits: [.trait(name: "Loader", condition: .when(traits: ["Differential"]))]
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
            url: "https://github.com/rule-codes/path",
            branch: "main"
        ),
        .package(
            url: "https://github.com/rule-codes/source",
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
        .package(url: "https://github.com/rule-codes/snapshot", branch: "main"),
        .package(url: "https://github.com/rule-codes/text", branch: "main", traits: ["Byte"]),
        .package(url: "https://github.com/rule-codes/ietf-rfc-6838", branch: "main"),
        .package(url: "https://github.com/rule-codes/time", branch: "main"),
        .package(url: "https://github.com/rule-codes/product", branch: "main", traits: ["Macro"]),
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
                .product(
                    name: "Sequence",
                    package: "sequence"
                ),
                .product(name: "Byte", package: "byte"),
                .product(name: "Carrier", package: "carrier"),
                .product(name: "Cardinal", package: "cardinal"),
                .product(name: "Snapshot", package: "snapshot"),
                .product(name: "IETF RFC 6838", package: "ietf-rfc-6838"),
                .product(name: "Product Macro", package: "product"),
                .product(name: "Arbitrary", package: "arbitrary", condition: .when(traits: ["Property"])),
                .product(name: "Random", package: "random", condition: .when(traits: ["Property"])),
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
                .product(name: "Sequence", package: "sequence"),
                .product(name: "Source", package: "source"),
                .product(name: "Tagged", package: "tagged"),
                .product(name: "Text", package: "text"),
                .product(name: "Sample", package: "sample"),
                .product(name: "Snapshot", package: "snapshot"),
                .product(name: "IETF RFC 6838", package: "ietf-rfc-6838"),
                .product(name: "Arbitrary", package: "arbitrary", condition: .when(traits: ["Property"])),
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
            name: "Test Apple",
            dependencies: [
                .target(name: "Test"),
                .product(name: "Path", package: "path", condition: .when(traits: ["Text"])),
                .product(name: "Source", package: "source", condition: .when(traits: ["Text"])),
                .product(name: "Text", package: "text", condition: .when(traits: ["Text"])),
                .product(name: "Tagged", package: "tagged", condition: .when(traits: ["Text"])),
                .product(name: "Byte", package: "byte", condition: .when(traits: ["Text"])),
                .product(name: "Cardinal", package: "cardinal", condition: .when(traits: ["Text"])),
                .product(name: "Arbitrary", package: "arbitrary", condition: .when(traits: ["Property"])),
            ]
        ),
        .testTarget(
            name: "Test Apple Tests",
            dependencies: [
                .target(name: "Test Apple"),
                .target(name: "Test"),
                .product(name: "Path", package: "path", condition: .when(traits: ["Text"])),
                .product(
                    name: "Source",
                    package: "source"
                ),
                .product(name: "Arbitrary", package: "arbitrary", condition: .when(traits: ["Property"])),
            ]
        ),
        .target(
            name: "Test Differential",
            dependencies: [
                .target(name: "Test"),
                .product(name: "Arbitrary", package: "arbitrary", condition: .when(traits: ["Differential"])),
                .product(name: "Byte", package: "byte", condition: .when(traits: ["Differential"])),
                .product(name: "Cardinal", package: "cardinal", condition: .when(traits: ["Differential"])),
                .product(name: "Random", package: "random", condition: .when(traits: ["Differential"])),
                .product(
                    name: "POSIX Loader",
                    package: "posix",
                    condition: .when(platforms: [.linux], traits: ["Differential"])
                ),
            ]
        ),
        .testTarget(
            name: "Test Differential Tests",
            dependencies: [
                .target(name: "Test"),
                .target(name: "Test Differential"),
                .product(name: "Arbitrary", package: "arbitrary", condition: .when(traits: ["Differential"])),
                .product(name: "Byte", package: "byte", condition: .when(traits: ["Differential"])),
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
