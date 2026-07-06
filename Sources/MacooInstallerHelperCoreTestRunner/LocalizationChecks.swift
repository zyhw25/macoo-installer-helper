import MacooInstallerHelperCore

func testChinesePreferredLanguageUsesSimplifiedChineseStrings() throws {
    let localization = Localization(preferredLanguages: ["zh-Hans-CN"])

    try expectEqual(localization.string(.dropIdle), "拖入打不开的 App")
    try expectEqual(localization.string(.anywhereTitle), "任何来源")
    try expectEqual(localization.string(.anywhereOn), "任何来源：开启")
    try expectEqual(
        localization.string(.openSettingsEnableAnywhereInstruction),
        "已打开“安全性与隐私”，请在“允许以下来源的应用程序”选择“任何来源”。"
    )
    try expectEqual(
        localization.string(.openSettingsDisableAnywhereInstruction),
        "已打开“安全性与隐私”，请在“允许以下来源的应用程序”选择“App Store 与已知开发者”。"
    )
}

func testUnsupportedPreferredLanguageFallsBackToEnglish() throws {
    let localization = Localization(preferredLanguages: ["fr-FR"])

    try expectEqual(localization.string(.dropIdle), "Drop an app that will not open")
    try expectEqual(localization.string(.anywhereOff), "Anywhere: Off")
}
