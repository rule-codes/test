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
        .library(name: "Test Apple Stream", targets: ["Test Apple Stream"]),
        .library(name: "Test Coverage", targets: ["Test Coverage"]),
        .library(name: "Test Differential", targets: ["Test Differential"]),
        .library(name: "Test Mutation", targets: ["Test Mutation"]),
    ],
    traits: [
        .trait(
            name: "Coverage",
            description:
                "Test Coverage: what a test run reached, read from the JSON that llvm-cov exports, with the places that no run can record. Takes swift-syntax."
        ),
        .trait(
            name: "Differential",
            description:
                "With Property, Test Differential: inputs from a seed that cross every block boundary, and what OpenSSL's libcrypto and libxcrypt compute, loaded at run time, to compare with."
        ),
        .trait(
            name: "Mutation",
            description:
                "Test Mutation: small changes of a package's source, each behind a number that the run states, which its tests should notice. Brings Test Coverage along. Takes swift-syntax."
        ),
        .trait(
            name: "Property",
            description:
                "Test.Property: a test run on many values made from a seed, a failure reported with the seed and the smallest value that still fails; with Text, its adapter to Apple's Testing in Test Apple."
        ),
        .trait(
            name: "Stream",
            description: "Test Apple Stream: the reader of the event stream that Apple's Testing writes, which does not take Testing itself."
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
            branch: "main",
            traits: [.trait(name: "SwiftSyntax", condition: .when(traits: ["Mutation"]))]
        ),
        .package(url: "https://github.com/rule-codes/ecma-48", branch: "main"),
        .package(url: "https://github.com/rule-codes/json", branch: "main"),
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
        .package(url: "https://github.com/swiftlang/swift-syntax.git", "604.0.0"..<"605.0.0"),
        .package(url: "https://github.com/rule-codes/standard-library-extensions", branch: "main"),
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
                .product(name: "Standard Library Extensions Test Support", package: "standard-library-extensions"),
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
                .product(name: "Standard Library Extensions Test Support", package: "standard-library-extensions"),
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
                .product(name: "Standard Library Extensions Test Support", package: "standard-library-extensions", condition: .when(traits: ["Differential"])),
            ]
        ),
        .target(
            name: "Test Coverage",
            dependencies: [
                .product(name: "Cardinal", package: "cardinal", condition: .when(traits: ["Coverage", "Mutation"])),
                .product(name: "Tagged", package: "tagged", condition: .when(traits: ["Coverage", "Mutation"])),
                .product(name: "Text", package: "text", condition: .when(traits: ["Coverage", "Mutation"])),
                .target(name: "Test"),
                .product(name: "Byte", package: "byte", condition: .when(traits: ["Coverage", "Mutation"])),
                .product(name: "JSON", package: "json", condition: .when(traits: ["Coverage", "Mutation"])),
                .product(name: "Path", package: "path", condition: .when(traits: ["Coverage", "Mutation"])),
                .product(name: "Product Macro", package: "product", condition: .when(traits: ["Coverage", "Mutation"])),
                .product(name: "SwiftParser", package: "swift-syntax", condition: .when(traits: ["Coverage", "Mutation"])),
                .product(name: "SwiftSyntax", package: "swift-syntax", condition: .when(traits: ["Coverage", "Mutation"])),
            ]
        ),
        .testTarget(
            name: "Test Coverage Tests",
            dependencies: [
                .product(name: "Cardinal", package: "cardinal", condition: .when(traits: ["Coverage", "Mutation"])),
                .product(name: "Tagged", package: "tagged", condition: .when(traits: ["Coverage", "Mutation"])),
                .product(name: "Text", package: "text", condition: .when(traits: ["Coverage", "Mutation"])),
                .target(name: "Test"),
                .target(name: "Test Coverage"),
                .product(name: "Byte", package: "byte", condition: .when(traits: ["Coverage", "Mutation"])),
                .product(name: "JSON", package: "json", condition: .when(traits: ["Coverage", "Mutation"])),
                .product(name: "Path", package: "path", condition: .when(traits: ["Coverage", "Mutation"])),
            ]
        ),
        .target(
            name: "Test Mutation",
            dependencies: [
                .product(name: "Cardinal", package: "cardinal", condition: .when(traits: ["Mutation"])),
                .product(name: "Tagged", package: "tagged", condition: .when(traits: ["Mutation"])),
                .product(name: "Text", package: "text", condition: .when(traits: ["Mutation"])),
                .target(name: "Test"),
                .target(name: "Test Coverage"),
                .product(name: "ECMA 48", package: "ecma-48", condition: .when(traits: ["Mutation"])),
                .product(name: "Path", package: "path", condition: .when(traits: ["Mutation"])),
                .product(name: "Source", package: "source", condition: .when(traits: ["Mutation"])),
                .product(name: "Source Identity", package: "source", condition: .when(traits: ["Mutation"])),
                .product(name: "SwiftOperators", package: "swift-syntax", condition: .when(traits: ["Mutation"])),
                .product(name: "SwiftParser", package: "swift-syntax", condition: .when(traits: ["Mutation"])),
                .product(name: "SwiftSyntax", package: "swift-syntax", condition: .when(traits: ["Mutation"])),
            ]
        ),
        .testTarget(
            name: "Test Mutation Tests",
            dependencies: [
                .product(name: "Cardinal", package: "cardinal", condition: .when(traits: ["Mutation"])),
                .product(name: "Tagged", package: "tagged", condition: .when(traits: ["Mutation"])),
                .product(name: "Text", package: "text", condition: .when(traits: ["Mutation"])),
                .target(name: "Test"),
                .target(name: "Test Coverage"),
                .target(name: "Test Mutation"),
                .product(name: "Path", package: "path", condition: .when(traits: ["Mutation"])),
                .product(name: "Source", package: "source", condition: .when(traits: ["Mutation"])),
                .product(name: "Source Identity", package: "source", condition: .when(traits: ["Mutation"])),
            ]
        ),
        .target(
            name: "Test Apple Stream",
            dependencies: [
                .target(name: "Test"),
                .product(name: "JSON", package: "json", condition: .when(traits: ["Stream"])),
                .product(name: "Product Macro", package: "product", condition: .when(traits: ["Stream"])),
            ]
        ),
        .testTarget(
            name: "Test Apple Stream Tests",
            dependencies: [
                .target(name: "Test"),
                .target(name: "Test Apple Stream"),
                .product(name: "JSON", package: "json", condition: .when(traits: ["Stream"])),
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
