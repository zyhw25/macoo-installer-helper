import MacooInstallerHelperCore

func testQuotesSpacesAndSingleQuotesForPrivilegedShellFallback() throws {
    try expectEqual(ShellQuoter.quote("/tmp/A B's.app"), "'/tmp/A B'\\''s.app'")
}

func testQuotesEmptyArgument() throws {
    try expectEqual(ShellQuoter.quote(""), "''")
}
