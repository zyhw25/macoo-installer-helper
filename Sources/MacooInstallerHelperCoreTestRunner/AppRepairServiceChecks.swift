import Foundation
import MacooInstallerHelperCore

func testRepairUsesStructuredXattrArgumentsAndOpensAppAfterVerification() throws {
    try withTemporaryDirectory { temporaryDirectory in
        let appURL = try makeAppBundle(named: "My App.app", in: temporaryDirectory)
        let runner = FakeCommandRunner(results: [
            CommandResult(exitCode: 0, standardOutput: "", standardError: ""),
            CommandResult(exitCode: 1, standardOutput: "", standardError: "No such xattr: com.apple.quarantine")
        ])
        let privilegeRunner = FakePrivilegeRunner()
        let opener = FakeAppOpener()
        let service = AppRepairService(
            commandRunner: runner,
            privilegeRunner: privilegeRunner,
            opener: opener,
            validator: AppBundleValidator()
        )

        let result = service.repairAndOpen(appURL)

        try expectEqual(result, .repairedAndOpened)
        try expectEqual(runner.commands[0].executablePath, "/usr/bin/xattr")
        try expectEqual(runner.commands[0].arguments, ["-rd", "com.apple.quarantine", appURL.path])
        try expectEqual(runner.commands[1].arguments, ["-p", "com.apple.quarantine", appURL.path])
        try expectEqual(privilegeRunner.commands, [])
        try expectEqual(opener.openedURLs, [appURL])
    }
}

func testRepairRetriesWithPrivilegesWhenNormalRemovalDoesNotClearQuarantine() throws {
    try withTemporaryDirectory { temporaryDirectory in
        let appURL = try makeAppBundle(named: "Locked.app", in: temporaryDirectory)
        let runner = FakeCommandRunner(results: [
            CommandResult(exitCode: 1, standardOutput: "", standardError: "Permission denied"),
            CommandResult(exitCode: 0, standardOutput: "0081;blocked", standardError: ""),
            CommandResult(exitCode: 1, standardOutput: "", standardError: "No such xattr: com.apple.quarantine")
        ])
        let privilegeRunner = FakePrivilegeRunner(results: [
            CommandResult(exitCode: 0, standardOutput: "", standardError: "")
        ])
        let opener = FakeAppOpener()
        let service = AppRepairService(
            commandRunner: runner,
            privilegeRunner: privilegeRunner,
            opener: opener,
            validator: AppBundleValidator()
        )

        let result = service.repairAndOpen(appURL)

        try expectEqual(result, .repairedAndOpened)
        try expectEqual(privilegeRunner.commands.map(\.arguments), [
            ["-rd", "com.apple.quarantine", appURL.path]
        ])
        try expectEqual(opener.openedURLs, [appURL])
    }
}

func testRepairRejectsNonAppPathWithoutRunningCommands() throws {
    try withTemporaryDirectory { temporaryDirectory in
        let fileURL = temporaryDirectory.appendingPathComponent("tool.zip")
        try Data().write(to: fileURL)
        let runner = FakeCommandRunner()
        let service = AppRepairService(
            commandRunner: runner,
            privilegeRunner: FakePrivilegeRunner(),
            opener: FakeAppOpener(),
            validator: AppBundleValidator()
        )

        let result = service.repairAndOpen(fileURL)

        try expectEqual(result, .invalidApp)
        try expectEqual(runner.commands, [])
    }
}

func testRepairRemovesRealQuarantineAttributeFromTemporaryApp() throws {
    try withTemporaryDirectory { temporaryDirectory in
        let appURL = try makeAppBundle(named: "Real Quarantine.app", in: temporaryDirectory)
        let quarantineValue = "0081;MacooTest;Safari;"
        let setResult = ProcessCommandRunner().run(CommandInvocation(
            executablePath: "/usr/bin/xattr",
            arguments: ["-w", "com.apple.quarantine", quarantineValue, appURL.path]
        ))
        try expectEqual(setResult.exitCode, 0, "test setup should write quarantine attribute")

        let service = AppRepairService(
            commandRunner: ProcessCommandRunner(),
            privilegeRunner: FakePrivilegeRunner(),
            opener: FakeAppOpener(),
            validator: AppBundleValidator()
        )

        let result = service.repairAndOpen(appURL)

        try expectEqual(result, .repairedAndOpened)
        let verifyResult = ProcessCommandRunner().run(CommandInvocation(
            executablePath: "/usr/bin/xattr",
            arguments: ["-p", "com.apple.quarantine", appURL.path]
        ))
        try expectTrue(verifyResult.exitCode != 0 || verifyResult.standardOutput.isEmpty)
    }
}

func testRepairRejectsDmgFileWithHelpfulError() throws {
    try withTemporaryDirectory { temporaryDirectory in
        let dmgURL = temporaryDirectory.appendingPathComponent("Installer.dmg")
        try Data().write(to: dmgURL)
        let runner = FakeCommandRunner()
        let service = AppRepairService(
            commandRunner: runner,
            privilegeRunner: FakePrivilegeRunner(),
            opener: FakeAppOpener(),
            validator: AppBundleValidator()
        )

        let result = service.repairAndOpen(dmgURL)

        try expectEqual(result, .dmgDropped)
        try expectEqual(runner.commands, [])
    }
}

func testRepairRejectsReadOnlyVolumeApp() throws {
    try withTemporaryDirectory { temporaryDirectory in
        let appURL = try makeAppBundle(named: "ReadOnly.app", in: temporaryDirectory)
        let runner = FakeCommandRunner()
        let fakeVolumeChecker = FakeVolumeChecker(isReadOnly: true)
        let service = AppRepairService(
            commandRunner: runner,
            privilegeRunner: FakePrivilegeRunner(),
            opener: FakeAppOpener(),
            validator: AppBundleValidator(),
            volumeChecker: fakeVolumeChecker
        )

        let result = service.repairAndOpen(appURL)

        try expectEqual(result, .readOnlyVolume)
        try expectEqual(runner.commands, [])
    }
}

func testAdHocSignExecutesCodesignCommand() throws {
    try withTemporaryDirectory { temporaryDirectory in
        let appURL = try makeAppBundle(named: "SignMe.app", in: temporaryDirectory)
        let runner = FakeCommandRunner(results: [
            CommandResult(exitCode: 0, standardOutput: "", standardError: "")
        ])
        let service = AppRepairService(
            commandRunner: runner,
            privilegeRunner: FakePrivilegeRunner(),
            opener: FakeAppOpener(),
            validator: AppBundleValidator()
        )

        let success = service.adHocSign(appURL, usingPrivileges: false).succeeded

        try expectTrue(success)
        try expectEqual(runner.commands.first?.executablePath, "/usr/bin/codesign")
        try expectEqual(runner.commands.first?.arguments, ["--force", "--deep", "--sign", "-", appURL.path])
    }
}

func testAdHocSignFallsBackToPrivilegedWhenNeeded() throws {
    try withTemporaryDirectory { temporaryDirectory in
        let appURL = try makeAppBundle(named: "SignPrivileged.app", in: temporaryDirectory)
        let runner = FakeCommandRunner(results: [
            CommandResult(exitCode: 1, standardOutput: "", standardError: "permission denied")
        ])
        let privilegeRunner = FakePrivilegeRunner(results: [
            CommandResult(exitCode: 0, standardOutput: "", standardError: "")
        ])
        let service = AppRepairService(
            commandRunner: runner,
            privilegeRunner: privilegeRunner,
            opener: FakeAppOpener(),
            validator: AppBundleValidator()
        )

        let success = service.adHocSign(appURL, usingPrivileges: true).succeeded

        try expectTrue(success)
        try expectEqual(privilegeRunner.commands.first?.executablePath, "/usr/bin/codesign")
        try expectEqual(privilegeRunner.commands.first?.arguments, ["--force", "--deep", "--sign", "-", appURL.path])
    }
}

private func makeAppBundle(named name: String, in directory: URL) throws -> URL {
    let appURL = directory.appendingPathComponent(name, isDirectory: true)
    try FileManager.default.createDirectory(at: appURL, withIntermediateDirectories: true)
    return appURL
}
