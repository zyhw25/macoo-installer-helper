import AppKit
import Foundation

public enum AppRepairResult: Equatable {
    case invalidApp
    case repairedAndOpened
    case repairFailed
    case openFailed
}

public protocol AppOpening {
    func open(_ url: URL) -> Bool
}

public struct WorkspaceAppOpener: AppOpening {
    public init() {}

    public func open(_ url: URL) -> Bool {
        NSWorkspace.shared.open(url)
    }
}

public struct AppRepairService {
    private let commandRunner: CommandRunning
    private let privilegeRunner: PrivilegeRunning
    private let opener: AppOpening
    private let validator: AppBundleValidator

    public init(
        commandRunner: CommandRunning = ProcessCommandRunner(),
        privilegeRunner: PrivilegeRunning = AppleScriptPrivilegeRunner(),
        opener: AppOpening = WorkspaceAppOpener(),
        validator: AppBundleValidator = AppBundleValidator()
    ) {
        self.commandRunner = commandRunner
        self.privilegeRunner = privilegeRunner
        self.opener = opener
        self.validator = validator
    }

    public func repairAndOpen(_ appURL: URL) -> AppRepairResult {
        guard validator.isValidAppBundle(appURL) else {
            return .invalidApp
        }

        let removal = removeQuarantine(from: appURL, usingPrivileges: false)
        let removedAfterNormalAttempt = quarantineIsRemoved(from: appURL)

        if !removal.succeeded || !removedAfterNormalAttempt {
            let privilegedRemoval = removeQuarantine(from: appURL, usingPrivileges: true)
            guard privilegedRemoval.succeeded, quarantineIsRemoved(from: appURL) else {
                return .repairFailed
            }
        }

        return opener.open(appURL) ? .repairedAndOpened : .openFailed
    }

    private func removeQuarantine(from appURL: URL, usingPrivileges: Bool) -> CommandResult {
        let invocation = CommandInvocation(
            executablePath: "/usr/bin/xattr",
            arguments: ["-rd", "com.apple.quarantine", appURL.path]
        )

        if usingPrivileges {
            return privilegeRunner.runPrivileged(invocation)
        }
        return commandRunner.run(invocation)
    }

    private func quarantineIsRemoved(from appURL: URL) -> Bool {
        let invocation = CommandInvocation(
            executablePath: "/usr/bin/xattr",
            arguments: ["-p", "com.apple.quarantine", appURL.path]
        )
        let result = commandRunner.run(invocation)
        return result.exitCode != 0 || result.standardOutput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
}
