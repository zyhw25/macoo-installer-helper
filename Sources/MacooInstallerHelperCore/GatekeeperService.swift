import AppKit
import Foundation

public enum AnywhereState: Equatable {
    case on
    case off
    case unknown
}

public enum GatekeeperToggleResult: Equatable {
    case changed
    case requiresManualSettings
}

public protocol SystemSettingsOpening {
    func openPrivacyAndSecurity()
}

public struct WorkspaceSystemSettingsOpener: SystemSettingsOpening {
    public init() {}

    public func openPrivacyAndSecurity() {
        guard let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy") else {
            return
        }
        NSWorkspace.shared.open(url)
    }
}

public struct GatekeeperService {
    private let commandRunner: CommandRunning
    private let privilegeRunner: PrivilegeRunning
    private let settingsOpener: SystemSettingsOpening

    public init(
        commandRunner: CommandRunning = ProcessCommandRunner(),
        privilegeRunner: PrivilegeRunning = AppleScriptPrivilegeRunner(),
        settingsOpener: SystemSettingsOpening = WorkspaceSystemSettingsOpener()
    ) {
        self.commandRunner = commandRunner
        self.privilegeRunner = privilegeRunner
        self.settingsOpener = settingsOpener
    }

    public func currentAnywhereState() -> AnywhereState {
        let result = commandRunner.run(CommandInvocation(executablePath: "/usr/sbin/spctl", arguments: ["--status"]))
        let combined = (result.standardOutput + "\n" + result.standardError).lowercased()

        if combined.contains("assessments disabled") || combined.contains("disabled") {
            return .on
        }
        if combined.contains("assessments enabled") || combined.contains("enabled") {
            return .off
        }
        return .unknown
    }

    public func setAnywhereEnabled(_ enabled: Bool) -> GatekeeperToggleResult {
        let arguments = [enabled ? "--global-disable" : "--global-enable"]
        let invocation = CommandInvocation(executablePath: "/usr/sbin/spctl", arguments: arguments)

        let result = commandRunner.run(invocation)
        if result.succeeded {
            return .changed
        }

        if !enabled {
            settingsOpener.openPrivacyAndSecurity()
            return .requiresManualSettings
        }

        let privilegedResult = privilegeRunner.runPrivileged(invocation)
        if privilegedResult.succeeded {
            return .changed
        }

        settingsOpener.openPrivacyAndSecurity()
        return .requiresManualSettings
    }
}
