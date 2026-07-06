# Macoo Installer Helper Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build a minimal AppKit-based Macoo installation helper that removes quarantine from dragged `.app` bundles, opens repaired apps, and lets users view or toggle the system "Anywhere" Gatekeeper state.

**Architecture:** Use a Swift Package so the app can be built with Command Line Tools instead of requiring full Xcode. Keep system operations in a testable core module and keep AppKit window code in a thin executable target. Package the executable into a `.app` bundle with a script.

**Tech Stack:** Swift 6, Swift Package Manager, a lightweight executable test runner, AppKit, Foundation `Process`, `NSWorkspace`, localized `.strings` resources.

---

## File Structure

- Create `Package.swift`: Swift package definition with a core library, AppKit executable, and XCTest target.
- Create `Sources/MacooInstallerHelperCore/`: command execution, app repair, Gatekeeper, privilege, localization, and app validation services.
- Create `Sources/MacooInstallerHelperApp/`: AppKit entry point, controller, and drag-drop view.
- Create `Sources/MacooInstallerHelperCore/Resources/en.lproj/Localizable.strings`: English strings.
- Create `Sources/MacooInstallerHelperCore/Resources/zh-Hans.lproj/Localizable.strings`: Simplified Chinese strings.
- Create `Sources/MacooInstallerHelperCoreTestRunner/`: focused executable checks for localization, app validation, app repair flow, Gatekeeper flow, and shell quoting. This avoids requiring full Xcode just for XCTest.
- Create `scripts/build_app.sh`: release build plus `.app` bundle creation under `dist/`.

## Task 1: Core Tests First

**Files:**
- Create: `Sources/MacooInstallerHelperCoreTestRunner/LocalizationChecks.swift`
- Create: `Sources/MacooInstallerHelperCoreTestRunner/AppBundleValidatorChecks.swift`
- Create: `Sources/MacooInstallerHelperCoreTestRunner/AppRepairServiceChecks.swift`
- Create: `Sources/MacooInstallerHelperCoreTestRunner/GatekeeperServiceChecks.swift`
- Create: `Sources/MacooInstallerHelperCoreTestRunner/ShellQuoterChecks.swift`
- Create: `Sources/MacooInstallerHelperCoreTestRunner/TestSupport.swift`
- Create: `Sources/MacooInstallerHelperCoreTestRunner/main.swift`

- [ ] **Step 1: Write failing tests**

Add XCTest coverage for:

```swift
XCTAssertEqual(Localization(preferredLanguages: ["zh-Hans-CN"]).string(.dropIdle), "拖入打不开的 App")
XCTAssertEqual(Localization(preferredLanguages: ["fr-FR"]).string(.anywhereOff), "Anywhere: Off")
XCTAssertTrue(AppBundleValidator().isValidAppBundle(appURL))
XCTAssertFalse(AppBundleValidator().isValidAppBundle(nonAppURL))
XCTAssertEqual(ShellQuoter.quote("/tmp/A B's.app"), "'/tmp/A B'\\''s.app'")
```

Test app repair with fake runners:

```swift
let result = service.repairAndOpen(appURL)
XCTAssertEqual(runner.commands[0].arguments, ["-rd", "com.apple.quarantine", appURL.path])
XCTAssertEqual(runner.commands[1].arguments, ["-p", "com.apple.quarantine", appURL.path])
XCTAssertEqual(opener.openedURLs, [appURL])
XCTAssertEqual(result, .repairedAndOpened)
```

Test Gatekeeper with fake runners:

```swift
XCTAssertEqual(service.currentAnywhereState(), .off)
let result = service.setAnywhereEnabled(true)
XCTAssertEqual(runner.commands.last?.arguments, ["--master-disable"])
XCTAssertEqual(result, .changed)
```

- [ ] **Step 2: Run tests to verify red**

Run: `swift run MacooInstallerHelperCoreTestRunner`

Expected: fails because core types are not implemented yet.

## Task 2: Core Module

**Files:**
- Create: `Package.swift`
- Create: `Sources/MacooInstallerHelperCore/CommandRunner.swift`
- Create: `Sources/MacooInstallerHelperCore/ShellQuoter.swift`
- Create: `Sources/MacooInstallerHelperCore/AppBundleValidator.swift`
- Create: `Sources/MacooInstallerHelperCore/AppRepairService.swift`
- Create: `Sources/MacooInstallerHelperCore/GatekeeperService.swift`
- Create: `Sources/MacooInstallerHelperCore/PrivilegeService.swift`
- Create: `Sources/MacooInstallerHelperCore/Localization.swift`
- Create: localized `.strings` files.

- [ ] **Step 1: Implement minimal core**

Implement protocols and services so command execution uses `Process(executableURL:arguments:)`, not shell string concatenation. Implement privileged fallback through AppleScript with strict shell quoting.

- [ ] **Step 2: Run tests to verify green**

Run: `swift run MacooInstallerHelperCoreTestRunner`

Expected: all core tests pass.

## Task 3: AppKit Interface

**Files:**
- Create: `Sources/MacooInstallerHelperApp/main.swift`
- Create: `Sources/MacooInstallerHelperApp/AppController.swift`
- Create: `Sources/MacooInstallerHelperApp/DropAreaView.swift`

- [ ] **Step 1: Build single-window AppKit app**

Implement one window with a drag repair zone, status label, and "Anywhere" switch. The UI calls only the service layer.

- [ ] **Step 2: Run build**

Run: `swift build`

Expected: build succeeds.

## Task 4: App Bundle Script

**Files:**
- Create: `scripts/build_app.sh`

- [ ] **Step 1: Bundle the executable**

The script runs `swift build -c release`, creates `dist/Macoo安装助手.app`, writes `Info.plist`, copies the executable into `Contents/MacOS/`, and copies SwiftPM resource bundles into `Contents/Resources/`.

- [ ] **Step 2: Run package build**

Run: `scripts/build_app.sh`

Expected: `dist/Macoo安装助手.app/Contents/MacOS/MacooInstallerHelper` exists and `Info.plist` declares `LSMinimumSystemVersion` as `11.0`.

## Task 5: Final Verification

**Files:**
- Existing implementation files.

- [ ] **Step 1: Run unit tests**

Run: `swift run MacooInstallerHelperCoreTestRunner`

Expected: pass.

- [ ] **Step 2: Run debug build**

Run: `swift build`

Expected: pass.

- [ ] **Step 3: Run app bundle build**

Run: `scripts/build_app.sh`

Expected: pass and prints the absolute `.app` path.
