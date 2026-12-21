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
        .library(name: "Test Runner", targets: ["Test Runner"]),
        .library(name: "Test Inline Snapshot", targets: ["Test Inline Snapshot"]),
        .library(name: "Test Apple Testing Bridge", targets: ["Test Apple Testing Bridge"]),
        .library(name: "Test Runner Test Support", targets: ["Test Runner Test Support"]),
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
        .trait(
            name: "Runner",
            description: "Test Runner, Test Apple Testing Bridge and Test Runner Test Support: the runner, reporters, file-backed snapshots and performance."
        ),
        .trait(
            name: "SwiftSyntax",
            description: "Test Inline Snapshot: inline snapshots, which rewrite the test's source with swift-syntax.",
            enabledTraits: ["Runner"]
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
        .package(url: "https://github.com/rule-codes/iso-9899", branch: "main", traits: ["String"]),
        .package(url: "https://github.com/rule-codes/ascii", branch: "main"),
        .package(url: "https://github.com/rule-codes/binary", branch: "main"),
        .package(url: "https://github.com/rule-codes/time", branch: "main"),
        .package(url: "https://github.com/rule-codes/dependency", branch: "main"),
        .package(url: "https://github.com/rule-codes/ownership", branch: "main"),
        .package(url: "https://github.com/rule-codes/set", branch: "main"),
        .package(url: "https://github.com/rule-codes/hash-table", branch: "main"),
        .package(url: "https://github.com/rule-codes/tree", branch: "main", traits: ["Dictionary"]),
        .package(url: "https://github.com/rule-codes/kernel", branch: "main"),
        .package(url: "https://github.com/rule-codes/executor", branch: "main"),
        .package(url: "https://github.com/rule-codes/memory-mapping", branch: "main"),
        .package(url: "https://github.com/rule-codes/console", branch: "main"),
        .package(url: "https://github.com/rule-codes/path", branch: "main"),
        .package(url: "https://github.com/rule-codes/file-system", branch: "main", traits: ["Threads"]),
        .package(url: "https://github.com/rule-codes/thread", branch: "main"),
        .package(url: "https://github.com/rule-codes/json", branch: "main"),
        .package(url: "https://github.com/rule-codes/standard-library-extensions", branch: "main"),
        .package(url: "https://github.com/rule-codes/environment", branch: "main", traits: [.defaults, "Test", "TestApple"]),
        .package(url: "https://github.com/rule-codes/html-render", branch: "main"),
        .package(url: "https://github.com/rule-codes/iec-80000-13", branch: "main", traits: ["Formatter"]),
        .package(url: "https://github.com/swiftlang/swift-syntax.git", "604.0.0"..<"605.0.0"),
        .package(url: "https://github.com/rule-codes/buffer", branch: "main", traits: ["Linear", "Ring", "Sharing"]),
        .package(url: "https://github.com/rule-codes/formatter", branch: "main", traits: ["Number", "Time", "Conversions"]),
        .package(url: "https://github.com/rule-codes/memory", branch: "main"),
        .package(url: "https://github.com/rule-codes/iso-9945", branch: "main"),
        .package(url: "https://github.com/rule-codes/microsoft-windows-32", branch: "main", traits: ["Clock"]),
        .package(url: "https://github.com/rule-codes/storage", branch: "main", traits: ["Generational", "Memory"]),
        .package(url: "https://github.com/rule-codes/store", branch: "main"),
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
        .target(
            name: "Test Runner",
            dependencies: [
                .product(name: "Source", package: "source", condition: .when(traits: ["Runner"])),
                .product(name: "Snapshot", package: "snapshot", condition: .when(traits: ["Runner"])),
                .product(name: "ASCII", package: "ascii", condition: .when(traits: ["Runner"])),
                .product(name: "Ownership", package: "ownership", condition: .when(traits: ["Runner"])),
                .product(name: "Dependency", package: "dependency", condition: .when(traits: ["Runner"])),
                .product(name: "Executor", package: "executor", condition: .when(traits: ["Runner"])),
                .product(name: "Kernel", package: "kernel", condition: .when(traits: ["Runner"])),
                .product(name: "Environment", package: "environment", condition: .when(traits: ["Runner"])),
                .product(name: "Environment Test", package: "environment", condition: .when(traits: ["Runner"])),
                .product(name: "Set", package: "set", condition: .when(traits: ["Runner"])),
                .product(name: "Set Ordered", package: "set", condition: .when(traits: ["Runner"])),
                .product(name: "Tree Keyed", package: "tree", condition: .when(traits: ["Runner"])),
                .product(name: "Hash Table Indexed", package: "hash-table", condition: .when(traits: ["Runner"])),
                .product(name: "Hash Table", package: "hash-table", condition: .when(traits: ["Runner"])),
                .product(name: "Buffer Sharing", package: "buffer", condition: .when(traits: ["Runner"])),
                .product(name: "Buffer", package: "buffer", condition: .when(traits: ["Runner"])),
                .product(name: "Buffer Linear", package: "buffer", condition: .when(traits: ["Runner"])),
                .product(name: "Buffer Ring", package: "buffer", condition: .when(traits: ["Runner"])),
                .product(name: "Memory", package: "memory", condition: .when(traits: ["Runner"])),
                .product(name: "Storage", package: "storage", condition: .when(traits: ["Runner"])),
                .product(name: "Store", package: "store", condition: .when(traits: ["Runner"])),
                .product(name: "File System", package: "file-system", condition: .when(traits: ["Runner"])),
                .product(name: "JSON", package: "json", condition: .when(traits: ["Runner"])),
                .product(name: "ISO 9899 String", package: "iso-9899", condition: .when(traits: ["Runner"])),
                .product(name: "Byte", package: "byte", condition: .when(traits: ["Runner"])),
                .product(name: "Sample", package: "sample", condition: .when(traits: ["Runner"])),
                .product(name: "Time", package: "time", condition: .when(traits: ["Runner"])),
                .product(name: "Console", package: "console", condition: .when(traits: ["Runner"])),
                .product(name: "Memory Mapping", package: "memory-mapping", condition: .when(traits: ["Runner"])),
                .product(name: "Binary", package: "binary", condition: .when(traits: ["Runner"])),
                .product(name: "Thread", package: "thread", condition: .when(traits: ["Runner"])),
                .product(name: "IEC 80000-13 Formatting", package: "iec-80000-13", condition: .when(traits: ["Runner"])),
                .product(name: "Cardinal", package: "cardinal", condition: .when(traits: ["Runner"])),
                .product(name: "Formatter", package: "formatter", condition: .when(traits: ["Runner"])),
                .product(name: "Tagged", package: "tagged", condition: .when(traits: ["Runner"])),
                .product(name: "Standard Library Extensions", package: "standard-library-extensions", condition: .when(traits: ["Runner"])),
                .product(name: "Path", package: "path", condition: .when(traits: ["Runner"])),
                .product(
                    name: "ISO 9945 Kernel Time",
                    package: "iso-9945",
                    condition: .when(platforms: [.macOS, .iOS, .tvOS, .watchOS, .visionOS, .linux], traits: ["Runner"])
                ),
                .product(
                    name: "Microsoft Windows 32 Kernel Time",
                    package: "microsoft-windows-32",
                    condition: .when(platforms: [.windows], traits: ["Runner"])
                ),
            ]
        ),
        .target(
            name: "Test Inline Snapshot",
            dependencies: [
                .target(name: "Test Runner"),
                .target(name: "Test Apple Testing Bridge"),
                .product(name: "ISO 9899", package: "iso-9899", condition: .when(traits: ["SwiftSyntax"])),
                .product(name: "File System", package: "file-system", condition: .when(traits: ["SwiftSyntax"])),
                .product(name: "Snapshot", package: "snapshot", condition: .when(traits: ["SwiftSyntax"])),
                .product(name: "SwiftParser", package: "swift-syntax", condition: .when(traits: ["SwiftSyntax"])),
                .product(name: "SwiftSyntax", package: "swift-syntax", condition: .when(traits: ["SwiftSyntax"])),
                .product(name: "SwiftSyntaxBuilder", package: "swift-syntax", condition: .when(traits: ["SwiftSyntax"])),
            ]
        ),
        .target(
            name: "Test Apple Testing Bridge",
            dependencies: [
                .target(name: "Test Runner"),
                .product(name: "Environment Test Apple", package: "environment", condition: .when(traits: ["Runner"])),
                .product(name: "Dependency", package: "dependency", condition: .when(traits: ["Runner"])),
            ]
        ),
        .target(
            name: "Test Runner Test Support",
            dependencies: [
                .target(name: "Test Runner"),
                .product(name: "Kernel Test Support", package: "kernel", condition: .when(traits: ["Runner"])),
                .product(name: "File System Test Support", package: "file-system", condition: .when(traits: ["Runner"])),
            ],
            path: "Tests/Runner Support"
        ),
        .testTarget(
            name: "Test Runner Tests",
            dependencies: [
                .target(name: "Test Runner"),
                .target(name: "Test Inline Snapshot"),
                .target(name: "Test Runner Test Support"),
                .product(name: "HTML Render", package: "html-render", condition: .when(traits: ["Runner"])),
                .product(name: "JSON", package: "json", condition: .when(traits: ["Runner"])),
                .product(name: "Time", package: "time", condition: .when(traits: ["Runner"])),
                .product(name: "File System", package: "file-system", condition: .when(traits: ["Runner"])),
                .product(name: "Text", package: "text", condition: .when(traits: ["Runner"])),
                .product(name: "Numeric", package: "numeric", condition: .when(traits: ["Runner"])),
                .product(name: "Cardinal", package: "cardinal", condition: .when(traits: ["Runner"])),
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
