// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "UprootCore",
    platforms: [.macOS("26.0")],
    products: [.library(name: "UprootCore", targets: ["UprootCore"])],
    targets: [
        .target(name: "UprootCore"),
        // Read-only dry run: lists what would be removed. Contains no removal code.
        .executableTarget(name: "uproot-scan", dependencies: ["UprootCore"]),
        .testTarget(name: "UprootCoreTests", dependencies: ["UprootCore"]),
    ]
)
