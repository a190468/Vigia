// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Vigia",
    platforms: [.macOS(.v13)],
    products: [.executable(name: "Vigia", targets: ["Vigia"])],
    targets: [
        .executableTarget(
            name: "Vigia",
            path: "Sources/Vigia",
            resources: [.process("Resources")],
            swiftSettings: [.swiftLanguageMode(.v5)]
        )
    ]
)
