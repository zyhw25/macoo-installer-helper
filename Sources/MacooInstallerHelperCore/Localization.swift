import Foundation

public enum LocalizationKey: Sendable {
    case appName
    case windowTitle
    case dropIdle
    case dropActive
    case waitingDrop
    case repairing
    case repairedOpening
    case repairFailed
    case invalidApp
    case requestingPrivileges
    case enablingAnywhere
    case restoringDefaultProtection
    case readOnlyFailure
    case systemRestrictionOpenedSettings
    case anywhereTitle
    case anywhereOn
    case anywhereOff
    case openSettingsEnableAnywhereInstruction
    case openSettingsDisableAnywhereInstruction
    case macos15AnywhereInstruction
    case dmgDropped
    case readOnlyVolume
}

public struct Localization {
    public enum Language: Sendable {
        case simplifiedChinese
        case english
    }

    public let language: Language

    public init(preferredLanguages: [String] = Locale.preferredLanguages) {
        if preferredLanguages.first?.lowercased().hasPrefix("zh") == true {
            self.language = .simplifiedChinese
        } else {
            self.language = .english
        }
    }

    public func string(_ key: LocalizationKey) -> String {
        switch language {
        case .simplifiedChinese:
            return Self.zhHans[key] ?? Self.en[key] ?? ""
        case .english:
            return Self.en[key] ?? ""
        }
    }

    private static let zhHans: [LocalizationKey: String] = [
        .appName: "Macoo 安装助手",
        .windowTitle: "Macoo 安装助手",
        .dropIdle: "拖入打不开的 App",
        .dropActive: "松开开始修复",
        .waitingDrop: "等待拖入",
        .repairing: "正在修复...",
        .repairedOpening: "已修复，正在打开",
        .repairFailed: "修复失败",
        .invalidApp: "不是 App 文件",
        .requestingPrivileges: "正在请求管理员权限",
        .enablingAnywhere: "正在打开任何来源...",
        .restoringDefaultProtection: "正在恢复 App Store 与已知开发者",
        .readOnlyFailure: "修复失败，请检查 App 是否在只读磁盘中",
        .systemRestrictionOpenedSettings: "系统限制，已打开隐私与安全",
        .anywhereTitle: "任何来源",
        .anywhereOn: "任何来源：开启",
        .anywhereOff: "任何来源：关闭",
        .openSettingsEnableAnywhereInstruction: "已打开“安全性与隐私”，请在“允许以下来源的应用程序”选择“任何来源”。",
        .openSettingsDisableAnywhereInstruction: "已打开“安全性与隐私”，请在“允许以下来源的应用程序”选择“App Store 与已知开发者”。",
        .macos15AnywhereInstruction: "系统已放行第三方 App；若启动仍提示未验证，请到“系统设置 > 隐私与安全性”底部点击“仍要打开”。",
        .dmgDropped: "这是磁盘镜像文件，请双击打开后，将里面的 App 拖入此处",
        .readOnlyVolume: "该 App 位于只读磁盘（如 DMG 镜像）中，请先将其拖到“访达 > 应用程序”后再修复"
    ]

    private static let en: [LocalizationKey: String] = [
        .appName: "Macoo Installer Helper",
        .windowTitle: "Macoo Installer Helper",
        .dropIdle: "Drop an app that will not open",
        .dropActive: "Release to repair",
        .waitingDrop: "Waiting for an app",
        .repairing: "Repairing...",
        .repairedOpening: "Repaired, opening",
        .repairFailed: "Repair failed",
        .invalidApp: "Not an app file",
        .requestingPrivileges: "Requesting administrator privileges",
        .enablingAnywhere: "Turning on Anywhere...",
        .restoringDefaultProtection: "Restoring App Store and identified developers",
        .readOnlyFailure: "Repair failed. Check whether the app is on a read-only disk.",
        .systemRestrictionOpenedSettings: "System restriction. Privacy & Security is open.",
        .anywhereTitle: "Anywhere",
        .anywhereOn: "Anywhere: On",
        .anywhereOff: "Anywhere: Off",
        .openSettingsEnableAnywhereInstruction: "Privacy & Security is open. Select 'Anywhere' under 'Allow applications from'.",
        .openSettingsDisableAnywhereInstruction: "Privacy & Security is open. Select 'App Store and identified developers' under 'Allow applications from'.",
        .macos15AnywhereInstruction: "Third-party apps allowed in system. If blocked, click 'Open Anyway' at the bottom of Privacy & Security.",
        .dmgDropped: "This is a disk image file. Open it and drag the App inside here.",
        .readOnlyVolume: "The App is on a read-only disk (such as a DMG). Please drag it into Applications first."
    ]
}
