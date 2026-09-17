import Foundation
import MacooInstallerHelperCore

struct TestFailure: Error, CustomStringConvertible {
    let description: String
}

func expectEqual<T: Equatable>(
    _ actual: T,
    _ expected: T,
    _ message: String = "",
    file: StaticString = #file,
    line: UInt = #line
) throws {
    if actual != expected {
        let suffix = message.isEmpty ? "" : " - \(message)"
        throw TestFailure(description: "\(file):\(line): expected \(expected), got \(actual)\(suffix)")
    }
}

func expectTrue(
    _ value: Bool,
    _ message: String = "",
    file: StaticString = #file,
    line: UInt = #line
) throws {
    if !value {
        let suffix = message.isEmpty ? "" : " - \(message)"
        throw TestFailure(description: "\(file):\(line): expected true\(suffix)")
    }
}

func expectFalse(
    _ value: Bool,
    _ message: String = "",
    file: StaticString = #file,
    line: UInt = #line
) throws {
    if value {
        let suffix = message.isEmpty ? "" : " - \(message)"
        throw TestFailure(description: "\(file):\(line): expected false\(suffix)")
    }
}

func withTemporaryDirectory<T>(_ body: (URL) throws -> T) throws -> T {
    let directory = FileManager.default.temporaryDirectory
        .appendingPathComponent(UUID().uuidString, isDirectory: true)
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    defer {
        try? FileManager.default.removeItem(at: directory)
    }
    return try body(directory)
}

final class FakeCommandRunner: CommandRunning {
    private var queuedResults: [CommandResult]
    private(set) var commands: [CommandInvocation] = []

    init(results: [CommandResult] = []) {
        self.queuedResults = results
    }

    func run(_ invocation: CommandInvocation) -> CommandResult {
        commands.append(invocation)
        if queuedResults.isEmpty {
            return CommandResult(exitCode: 0, standardOutput: "", standardError: "")
        }
        return queuedResults.removeFirst()
    }
}

final class FakePrivilegeRunner: PrivilegeRunning {
    private var queuedResults: [CommandResult]
    private(set) var commands: [CommandInvocation] = []

    init(results: [CommandResult] = []) {
        self.queuedResults = results
    }

    func runPrivileged(_ invocation: CommandInvocation) -> CommandResult {
        commands.append(invocation)
        if queuedResults.isEmpty {
            return CommandResult(exitCode: 0, standardOutput: "", standardError: "")
        }
        return queuedResults.removeFirst()
    }
}

final class FakeAppOpener: AppOpening {
    private(set) var openedURLs: [URL] = []
    var shouldOpen = true

    func open(_ url: URL) -> Bool {
        openedURLs.append(url)
        return shouldOpen
    }
}

final class FakeSettingsOpener: SystemSettingsOpening {
    private(set) var openCount = 0

    func openPrivacyAndSecurity() {
        openCount += 1
    }
}

final class FakeVolumeChecker: VolumeChecking, @unchecked Sendable {
    var isReadOnlyResult: Bool

    init(isReadOnly: Bool = false) {
        self.isReadOnlyResult = isReadOnly
    }

    func isReadOnly(at url: URL) -> Bool {
        isReadOnlyResult
    }
}
