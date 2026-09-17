import Foundation

func testPackagedAppUsesSignedAppCompatibleResourceLayout() throws {
    let rootURL = URL(fileURLWithPath: FileManager.default.currentDirectoryPath, isDirectory: true)
    let appURL = rootURL.appendingPathComponent("dist/Macoo安装助手.app", isDirectory: true)

    var isDirectory: ObjCBool = false
    try expectTrue(
        FileManager.default.fileExists(atPath: appURL.path, isDirectory: &isDirectory) && isDirectory.boolValue,
        "Build the packaged app before running packaging checks."
    )

    var logoIsFile: ObjCBool = false
    let logoURL = appURL
        .appendingPathComponent("Contents/Resources", isDirectory: true)
        .appendingPathComponent("logo.png", isDirectory: false)
    try expectTrue(
        FileManager.default.fileExists(atPath: logoURL.path, isDirectory: &logoIsFile) && !logoIsFile.boolValue,
        "logo.png must be copied as a normal app resource."
    )

    var logoDarkIsFile: ObjCBool = false
    let logoDarkURL = appURL
        .appendingPathComponent("Contents/Resources", isDirectory: true)
        .appendingPathComponent("logo_dark.png", isDirectory: false)
    try expectTrue(
        FileManager.default.fileExists(atPath: logoDarkURL.path, isDirectory: &logoDarkIsFile) && !logoDarkIsFile.boolValue,
        "logo_dark.png must be copied as a normal app resource."
    )

    let rootBundleNames = [
        "MacooInstallerHelper_MacooInstallerHelperApp.bundle",
        "MacooInstallerHelper_MacooInstallerHelperCore.bundle"
    ]

    for bundleName in rootBundleNames {
        var bundleIsDirectory: ObjCBool = false
        let bundleURL = appURL.appendingPathComponent(bundleName, isDirectory: true)
        try expectFalse(
            FileManager.default.fileExists(atPath: bundleURL.path, isDirectory: &bundleIsDirectory) && bundleIsDirectory.boolValue,
            "\(bundleName) at the .app root prevents codesign from sealing the bundle."
        )
    }

    let executableURL = appURL
        .appendingPathComponent("Contents/MacOS", isDirectory: true)
        .appendingPathComponent("MacooInstallerHelper", isDirectory: false)
    let executableData = try Data(contentsOf: executableURL)

    try expectFalse(
        executableData.containsUTF8("resource_bundle_accessor.swift"),
        "Packaged executable must not depend on SwiftPM resource bundle accessors."
    )
    try expectFalse(
        executableData.containsUTF8("could not load resource bundle"),
        "Packaged executable must not contain SwiftPM resource bundle fatal errors."
    )
}

private extension Data {
    func containsUTF8(_ text: String) -> Bool {
        range(of: Data(text.utf8)) != nil
    }
}
