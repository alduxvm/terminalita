// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "Terminalita",
    platforms: [.macOS(.v12)],
    targets: [
        .executableTarget(
            name: "Terminalita",
            path: "Sources/Terminalita"
        ),
        .testTarget(
            name: "TerminalitaTests",
            dependencies: ["Terminalita"]
        ),
    ]
)
