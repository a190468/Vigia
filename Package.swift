// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "NetScanner",
    platforms: [.macOS(.v13)],
    products: [.executable(name: "NetScanner", targets: ["NetScanner"])],
    targets: [
        .executableTarget(
            name: "NetScanner",
            path: "Sources/NetScanner",
            resources: [.process("Resources")],
            swiftSettings: [.swiftLanguageMode(.v5)]
        )
    ]
)
