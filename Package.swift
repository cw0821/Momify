// swift-tools-version:5.9

import PackageDescription

let package = Package(
    name: "Momify",
    platforms: [.macOS(.v12)],
    products: [
        .executable(name: "Momify", targets: ["Momify"])
    ],
    dependencies: [],
    targets: [
        .executableTarget(
            name: "Momify",
            dependencies: ["AppLib"],
            path: "Sources/MomifyExecutable"
        ),
        .target(
            name: "AppLib",
            path: "Sources/App"
        )
    ]
)
