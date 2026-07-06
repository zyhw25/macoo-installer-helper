import MacooInstallerHelperCore

func testBrandingWebsiteURLIsMacooVip() throws {
    try expectEqual(Branding.websiteDisplayName, "macoo.vip")
    try expectEqual(Branding.websiteURL.absoluteString, "https://macoo.vip")
}

func testBrandingStyleUsesBlackWebsiteTextAndMacooSwitchTint() throws {
    try expectEqual(Branding.websiteTextColorHex, "000000")
    try expectEqual(Branding.anywhereSwitchTintHex, "457A66")
}
