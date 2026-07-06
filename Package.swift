// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "MacooInstallerHelper",
    defaultLocalization: "en",
    platforms: [
        .macOS(.v11)
    ],
    products: [
        .library(
            name: "MacooInstallerHelperCore",
            targets: ["MacooInstallerHelperCore"]
        ),
        .executable(
            name: "MacooInstallerHelper",
            targets: ["MacooInstallerHelperApp"]
        ),
        .executable(
            name: "MacooInstallerHelperCoreTestRunner",
            targets: ["MacooInstallerHelperCoreTestRunner"]
        )
    ],
    targets: [
        .target(
            name: "MacooInstallerHelperCore",
            resources: [
                .process("Resources")
            ]
        ),
        .executableTarget(
            name: "MacooInstallerHelperApp",
            dependencies: ["MacooInstallerHelperCore"],
            resources: [
                .process("Resources")
            ]
        ),
        .executableTarget(
            name: "MacooInstallerHelperCoreTestRunner",
            dependencies: ["MacooInstallerHelperCore"]
        )
    ]
)
