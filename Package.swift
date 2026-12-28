// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "Tavern",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .executable(name: "Tavern", targets: ["Tavern"]),
        .executable(name: "tavern-screenshot-helper", targets: ["TavernScreenshotHelper"])
    ],
    targets: [
        .executableTarget(
            name: "Tavern",
            path: "Sources/Tavern",
            resources: [
                .process("Resources")
            ],
            linkerSettings: [
                .linkedFramework("AppKit"),
                .linkedFramework("GameController"),
                .linkedFramework("Metal"),
                .linkedFramework("UniformTypeIdentifiers")
            ]
        ),
        .executableTarget(
            name: "TavernScreenshotHelper",
            path: "Sources/TavernScreenshotHelper",
            linkerSettings: [
                .linkedFramework("AppKit"),
                .linkedFramework("GameController")
            ]
        )
    ]
)
