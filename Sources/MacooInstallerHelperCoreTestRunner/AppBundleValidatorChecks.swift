import Foundation
import MacooInstallerHelperCore

func testAcceptsExistingAppBundleDirectory() throws {
    try withTemporaryDirectory { temporaryDirectory in
        let appURL = temporaryDirectory.appendingPathComponent("含 空格.app", isDirectory: true)
        try FileManager.default.createDirectory(at: appURL, withIntermediateDirectories: true)

        try expectTrue(AppBundleValidator().isValidAppBundle(appURL))
    }
}

func testRejectsNonAppFile() throws {
    try withTemporaryDirectory { temporaryDirectory in
        let fileURL = temporaryDirectory.appendingPathComponent("Read Me.txt")
        try "not an app".write(to: fileURL, atomically: true, encoding: .utf8)

        try expectFalse(AppBundleValidator().isValidAppBundle(fileURL))
    }
}

func testRejectsMissingAppBundle() throws {
    try withTemporaryDirectory { temporaryDirectory in
        let missingURL = temporaryDirectory.appendingPathComponent("Missing.app", isDirectory: true)

        try expectFalse(AppBundleValidator().isValidAppBundle(missingURL))
    }
}
