// swift-tools-version:6.0

// Micro-benchmarks for Hebcal's Hebrew calendar arithmetic.
// Run from this directory with: swift run -c release
// Kept as a separate package so the library's manifest has no extra targets.

import PackageDescription

let package = Package(
    name: "HDateBenchmarks",
    platforms: [
        .macOS(.v13),
    ],
    dependencies: [
        .package(name: "Hebcal", path: ".."),
    ],
    targets: [
        .executableTarget(
            name: "HDateBenchmarks",
            dependencies: [.product(name: "Hebcal", package: "Hebcal")]
        ),
    ],
    swiftLanguageModes: [.v6]
)
