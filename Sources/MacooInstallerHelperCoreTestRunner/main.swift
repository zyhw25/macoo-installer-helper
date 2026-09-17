import Foundation

let tests: [(String, () throws -> Void)] = [
    ("Chinese preferred language uses Simplified Chinese", testChinesePreferredLanguageUsesSimplifiedChineseStrings),
    ("Unsupported preferred language falls back to English", testUnsupportedPreferredLanguageFallsBackToEnglish),
    ("Branding website URL is macoo.vip", testBrandingWebsiteURLIsMacooVip),
    ("Branding style uses black website text and Macoo switch tint", testBrandingStyleUsesBlackWebsiteTextAndMacooSwitchTint),
    ("Validator accepts existing app bundle directory", testAcceptsExistingAppBundleDirectory),
    ("Validator rejects non-app file", testRejectsNonAppFile),
    ("Validator rejects missing app bundle", testRejectsMissingAppBundle),
    ("Shell quoter handles spaces and single quotes", testQuotesSpacesAndSingleQuotesForPrivilegedShellFallback),
    ("Shell quoter handles empty argument", testQuotesEmptyArgument),
    ("Repair uses structured xattr arguments and opens app", testRepairUsesStructuredXattrArgumentsAndOpensAppAfterVerification),
    ("Repair retries with privileges", testRepairRetriesWithPrivilegesWhenNormalRemovalDoesNotClearQuarantine),
    ("Repair rejects non-app path without commands", testRepairRejectsNonAppPathWithoutRunningCommands),
    ("Repair rejects DMG file with helpful error", testRepairRejectsDmgFileWithHelpfulError),
    ("Repair rejects app on read-only volume", testRepairRejectsReadOnlyVolumeApp),
    ("Ad-hoc sign executes codesign command", testAdHocSignExecutesCodesignCommand),
    ("Ad-hoc sign falls back to privileges when needed", testAdHocSignFallsBackToPrivilegedWhenNeeded),
    ("Repair removes a real quarantine attribute from a temporary app", testRepairRemovesRealQuarantineAttributeFromTemporaryApp),
    ("Gatekeeper reads disabled assessments as anywhere on", testReadsDisabledAssessmentsAsAnywhereOn),
    ("Gatekeeper enables anywhere with global disable", testEnablesAnywhereWithGlobalDisableCommand),
    ("Gatekeeper disables anywhere with global enable without privilege when possible", testDisablesAnywhereWithGlobalEnableCommandWithoutPrivilegeWhenNormalCommandSucceeds),
    ("Gatekeeper opens settings after failed privileged enable toggle", testEnablingAnywhereFallsBackToPrivilegedToggleBeforeOpeningSystemSettings),
    ("Gatekeeper disables anywhere with privileged fallback", testDisablingAnywhereFallsBackToPrivilegedToggleAndSucceeds),
    ("Gatekeeper opens settings when disabling anywhere fails privileged toggle", testDisablingAnywhereOpensSettingsWhenPrivilegedCommandAlsoFails),
    ("Packaged app uses signed-app-compatible resource layout", testPackagedAppUsesSignedAppCompatibleResourceLayout)
]

var failures = 0

for (name, test) in tests {
    do {
        try test()
        print("PASS \(name)")
    } catch {
        failures += 1
        print("FAIL \(name): \(error)")
    }
}

if failures == 0 {
    print("All \(tests.count) checks passed.")
    exit(0)
}

print("\(failures) check(s) failed.")
exit(1)
