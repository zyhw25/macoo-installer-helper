import AppKit
import Foundation

public enum AppRepairResult: Equatable {
    case invalidApp
    case dmgDropped
    case readOnlyVolume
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

public protocol VolumeChecking: Sendable {
    func isReadOnly(at url: URL) -> Bool
}

public struct FileSystemVolumeChecker: VolumeChecking {
    public init() {}

    public func isReadOnly(at url: URL) -> Bool {
        var stat = statfs()
        let path = (url.path as NSString).fileSystemRepresentation
        if statfs(path, &stat) == 0 {
            let isMntReadOnly = (stat.f_flags & UInt32(MNT_RDONLY)) != 0
            if isMntReadOnly {
                return true
            }
        }
        return !FileManager.default.isWritableFile(atPath: url.path)
    }
}

public struct AppRepairService {
    private let commandRunner: CommandRunning
    private let privilegeRunner: PrivilegeRunning
    private let opener: AppOpening
    private let validator: AppBundleValidator
    private let volumeChecker: VolumeChecking

    public init(
        commandRunner: CommandRunning = ProcessCommandRunner(),
        privilegeRunner: PrivilegeRunning = AppleScriptPrivilegeRunner(),
        opener: AppOpening = WorkspaceAppOpener(),
        validator: AppBundleValidator = AppBundleValidator(),
        volumeChecker: VolumeChecking = FileSystemVolumeChecker()
    ) {
        self.commandRunner = commandRunner
        self.privilegeRunner = privilegeRunner
        self.opener = opener
        self.validator = validator
        self.volumeChecker = volumeChecker
    }

    public func repairAndOpen(_ appURL: URL) -> AppRepairResult {
        if appURL.pathExtension.caseInsensitiveCompare("dmg") == .orderedSame {
            return .dmgDropped
        }

        guard validator.isValidAppBundle(appURL) else {
            return .invalidApp
        }

        if volumeChecker.isReadOnly(at: appURL) {
            return .readOnlyVolume
        }

        var needPrivileges = false
        let removal = removeQuarantine(from: appURL, usingPrivileges: false)
        let removedAfterNormalAttempt = quarantineIsRemoved(from: appURL)

        if !removal.succeeded || !removedAfterNormalAttempt {
            needPrivileges = true
            let privilegedRemoval = removeQuarantine(from: appURL, usingPrivileges: true)
            guard privilegedRemoval.succeeded, quarantineIsRemoved(from: appURL) else {
                return .repairFailed
            }
        }

        if opener.open(appURL) {
            return .repairedAndOpened
        }

        let signResult = adHocSign(appURL, usingPrivileges: needPrivileges)
        if signResult.succeeded && opener.open(appURL) {
            return .repairedAndOpened
        }

        if !needPrivileges {
            let privilegedSign = adHocSign(appURL, usingPrivileges: true)
            if privilegedSign.succeeded && opener.open(appURL) {
                return .repairedAndOpened
            }
        }

        return .openFailed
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

    public func adHocSign(_ appURL: URL, usingPrivileges: Bool = false) -> CommandResult {
        let invocation = CommandInvocation(
            executablePath: "/usr/bin/codesign",
            arguments: ["--force", "--deep", "--sign", "-", appURL.path]
        )

        if usingPrivileges {
            return privilegeRunner.runPrivileged(invocation)
        }
        return commandRunner.run(invocation)
    }
}
