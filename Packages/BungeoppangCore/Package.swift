// swift-tools-version: 5.10
import PackageDescription

let package = Package(
    name: "BungeoppangCore",
    platforms: [
        .iOS(.v17),
        .macOS(.v14)
    ],
    products: [
        .library(
            name: "BungeoppangCore",
            targets: ["BungeoppangCore"]
        )
    ],
    targets: [
        .target(
            name: "BungeoppangCore"
        ),
        .testTarget(
            name: "BungeoppangCoreTests",
            dependencies: ["BungeoppangCore"]
        )
    ]
)
