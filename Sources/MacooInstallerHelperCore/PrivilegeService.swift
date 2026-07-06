import Foundation

public protocol PrivilegeRunning {
    func runPrivileged(_ invocation: CommandInvocation) -> CommandResult
}

public struct AppleScriptPrivilegeRunner: PrivilegeRunning {
    public init() {}

    public func runPrivileged(_ invocation: CommandInvocation) -> CommandResult {
        let command = ShellQuoter.commandString(for: invocation)
        let escapedCommand = ShellQuoter.appleScriptStringLiteral(command)
        let script = "do shell script \"\(escapedCommand)\" with administrator privileges"

        var errorInfo: NSDictionary?
        guard let appleScript = NSAppleScript(source: script) else {
            return CommandResult(exitCode: 1, standardOutput: "", standardError: "Unable to create AppleScript.")
        }

        let result = appleScript.executeAndReturnError(&errorInfo)
        if let errorInfo {
            return CommandResult(exitCode: 1, standardOutput: "", standardError: errorInfo.description)
        }

        return CommandResult(exitCode: 0, standardOutput: result.stringValue ?? "", standardError: "")
    }
}
