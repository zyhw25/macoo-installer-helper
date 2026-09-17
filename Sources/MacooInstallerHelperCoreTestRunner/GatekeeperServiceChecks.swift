import MacooInstallerHelperCore

func testReadsDisabledAssessmentsAsAnywhereOn() throws {
    let runner = FakeCommandRunner(results: [
        CommandResult(exitCode: 0, standardOutput: "assessments disabled\n", standardError: "")
    ])
    let service = GatekeeperService(commandRunner: runner, privilegeRunner: FakePrivilegeRunner(), settingsOpener: FakeSettingsOpener())

    try expectEqual(service.currentAnywhereState(), .on)
    try expectEqual(runner.commands.first?.arguments, ["--status"])
}

func testEnablesAnywhereWithGlobalDisableCommand() throws {
    let runner = FakeCommandRunner(results: [
        CommandResult(exitCode: 0, standardOutput: "", standardError: "")
    ])
    let privilegeRunner = FakePrivilegeRunner()
    let settingsOpener = FakeSettingsOpener()
    let service = GatekeeperService(commandRunner: runner, privilegeRunner: privilegeRunner, settingsOpener: settingsOpener)

    let result = service.setAnywhereEnabled(true)

    try expectEqual(result, .changed)
    try expectEqual(runner.commands.first?.executablePath, "/usr/sbin/spctl")
    try expectEqual(runner.commands.first?.arguments, ["--global-disable"])
    try expectEqual(privilegeRunner.commands, [])
    try expectEqual(settingsOpener.openCount, 0)
}

func testDisablesAnywhereWithGlobalEnableCommandWithoutPrivilegeWhenNormalCommandSucceeds() throws {
    let runner = FakeCommandRunner(results: [
        CommandResult(exitCode: 0, standardOutput: "", standardError: "")
    ])
    let privilegeRunner = FakePrivilegeRunner()
    let settingsOpener = FakeSettingsOpener()
    let service = GatekeeperService(commandRunner: runner, privilegeRunner: privilegeRunner, settingsOpener: settingsOpener)

    let result = service.setAnywhereEnabled(false)

    try expectEqual(result, .changed)
    try expectEqual(runner.commands.first?.executablePath, "/usr/sbin/spctl")
    try expectEqual(runner.commands.first?.arguments, ["--global-enable"])
    try expectEqual(privilegeRunner.commands, [])
    try expectEqual(settingsOpener.openCount, 0)
}

func testEnablingAnywhereFallsBackToPrivilegedToggleBeforeOpeningSystemSettings() throws {
    let runner = FakeCommandRunner(results: [
        CommandResult(exitCode: 1, standardOutput: "", standardError: "operation not permitted")
    ])
    let privilegeRunner = FakePrivilegeRunner(results: [
        CommandResult(exitCode: 1, standardOutput: "", standardError: "not allowed")
    ])
    let settingsOpener = FakeSettingsOpener()
    let service = GatekeeperService(commandRunner: runner, privilegeRunner: privilegeRunner, settingsOpener: settingsOpener)

    let result = service.setAnywhereEnabled(true)

    try expectEqual(result, .requiresManualSettings)
    try expectEqual(privilegeRunner.commands.first?.arguments, ["--global-disable"])
    try expectEqual(settingsOpener.openCount, 1)
}

func testDisablingAnywhereFallsBackToPrivilegedToggleAndSucceeds() throws {
    let runner = FakeCommandRunner(results: [
        CommandResult(exitCode: 1, standardOutput: "", standardError: "requires root")
    ])
    let privilegeRunner = FakePrivilegeRunner(results: [
        CommandResult(exitCode: 0, standardOutput: "", standardError: "")
    ])
    let settingsOpener = FakeSettingsOpener()
    let service = GatekeeperService(commandRunner: runner, privilegeRunner: privilegeRunner, settingsOpener: settingsOpener)

    let result = service.setAnywhereEnabled(false)

    try expectEqual(result, .changed)
    try expectEqual(runner.commands.first?.arguments, ["--global-enable"])
    try expectEqual(privilegeRunner.commands.first?.arguments, ["--global-enable"])
    try expectEqual(settingsOpener.openCount, 0)
}

func testDisablingAnywhereOpensSettingsWhenPrivilegedCommandAlsoFails() throws {
    let runner = FakeCommandRunner(results: [
        CommandResult(exitCode: 1, standardOutput: "", standardError: "requires root")
    ])
    let privilegeRunner = FakePrivilegeRunner(results: [
        CommandResult(exitCode: 1, standardOutput: "", standardError: "cancelled")
    ])
    let settingsOpener = FakeSettingsOpener()
    let service = GatekeeperService(commandRunner: runner, privilegeRunner: privilegeRunner, settingsOpener: settingsOpener)

    let result = service.setAnywhereEnabled(false)

    try expectEqual(result, .requiresManualSettings)
    try expectEqual(runner.commands.first?.arguments, ["--global-enable"])
    try expectEqual(privilegeRunner.commands.first?.arguments, ["--global-enable"])
    try expectEqual(settingsOpener.openCount, 1)
}
