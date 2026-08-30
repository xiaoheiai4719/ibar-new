// swift-tools-version: 5.10

import PackageDescription

let package = Package(
    name: "iBarCore",
    platforms: [
        .macOS(.v13),
    ],
    products: [
        .executable(name: "ibar_new", targets: ["iBarApp"]),
        .library(name: "iBarKit", targets: ["iBarKit"]),
    ],
    targets: [
        .target(name: "iBarKit"),
        .executableTarget(
            name: "iBarApp",
            dependencies: ["iBarKit"]
        ),
        .testTarget(
            name: "iBarKitTests",
            dependencies: ["iBarKit"]
        ),
    ],
    swiftLanguageVersions: [.v5]
)
