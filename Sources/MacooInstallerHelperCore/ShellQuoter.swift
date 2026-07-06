import Foundation

public enum ShellQuoter {
    public static func quote(_ argument: String) -> String {
        if argument.isEmpty {
            return "''"
        }
        return "'" + argument.replacingOccurrences(of: "'", with: "'\\''") + "'"
    }

    public static func commandString(for invocation: CommandInvocation) -> String {
        ([quote(invocation.executablePath)] + invocation.arguments.map(quote)).joined(separator: " ")
    }

    public static func appleScriptStringLiteral(_ value: String) -> String {
        value
            .replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "\"", with: "\\\"")
    }
}
