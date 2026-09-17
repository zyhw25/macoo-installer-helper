import AppKit
import MacooInstallerHelperCore

@MainActor
final class AppController: NSObject {
    private let localization: Localization
    private let appRepairService: AppRepairService
    private let gatekeeperService: GatekeeperService

    private let window: NSWindow
    private let dropAreaView: DropAreaView
    private let statusLabel = NSTextField(labelWithString: "")
    private let anywhereSwitch = NSSwitch()
    private let websiteLink = WebsiteLinkButton(
        title: Branding.websiteDisplayName,
        url: Branding.websiteURL
    )
    private var logoImageView: DynamicImageView?
    private var manualSettingsRefreshTimer: Timer?
    private var manualSettingsRefreshAttemptsRemaining = 0
    private var expectedManualSettingsState: AnywhereState?

    init(
        localization: Localization,
        appRepairService: AppRepairService = AppRepairService(),
        gatekeeperService: GatekeeperService = GatekeeperService()
    ) {
        self.localization = localization
        self.appRepairService = appRepairService
        self.gatekeeperService = gatekeeperService
        self.window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 520, height: 480),
            styleMask: [.titled, .closable, .miniaturizable],
            backing: .buffered,
            defer: false
        )
        self.dropAreaView = DropAreaView(localization: localization)
        super.init()
        configureWindow()
        configureContent()
        refreshAnywhereState()
        observeActivation()
    }

    func showWindow() {
        window.makeKeyAndOrderFront(nil)
    }

    private func configureWindow() {
        window.title = localization.string(.windowTitle)
        window.center()
        window.isReleasedWhenClosed = false
    }

    private func configureContent() {
        let contentView = NSView()
        window.contentView = contentView

        let stack = NSStackView()
        stack.orientation = .vertical
        stack.alignment = .centerX
        stack.spacing = 18
        stack.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(stack)

        let logoView = makeLogoImageView()
        stack.addArrangedSubview(logoView)

        dropAreaView.translatesAutoresizingMaskIntoConstraints = false
        dropAreaView.onAppURLDropped = { [weak self] url in
            self?.repairDroppedApp(at: url)
        }
        stack.addArrangedSubview(dropAreaView)

        statusLabel.stringValue = localization.string(.waitingDrop)
        statusLabel.font = .systemFont(ofSize: 14)
        statusLabel.textColor = .secondaryLabelColor
        statusLabel.alignment = .center
        statusLabel.lineBreakMode = .byWordWrapping
        statusLabel.maximumNumberOfLines = 2
        stack.addArrangedSubview(statusLabel)

        let gatekeeperStack = NSStackView()
        gatekeeperStack.orientation = .horizontal
        gatekeeperStack.alignment = .centerY
        gatekeeperStack.spacing = 12
        gatekeeperStack.translatesAutoresizingMaskIntoConstraints = false

        let anywhereTitle = NSTextField(labelWithString: localization.string(.anywhereTitle))
        anywhereTitle.font = .systemFont(ofSize: 16, weight: .semibold)

        anywhereSwitch.translatesAutoresizingMaskIntoConstraints = false
        anywhereSwitch.target = self
        anywhereSwitch.action = #selector(anywhereSwitchChanged(_:))
        anywhereSwitch.setAccessibilityLabel(localization.string(.anywhereTitle))

        gatekeeperStack.addArrangedSubview(anywhereTitle)
        gatekeeperStack.addArrangedSubview(anywhereSwitch)
        stack.addArrangedSubview(gatekeeperStack)

        stack.addArrangedSubview(websiteLink)

        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 28),
            stack.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -28),
            stack.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 24),
            stack.bottomAnchor.constraint(lessThanOrEqualTo: contentView.bottomAnchor, constant: -20),

            logoView.widthAnchor.constraint(equalToConstant: 230),
            logoView.heightAnchor.constraint(equalToConstant: 96),
            dropAreaView.widthAnchor.constraint(equalTo: stack.widthAnchor),
            dropAreaView.heightAnchor.constraint(equalToConstant: 165),
            statusLabel.widthAnchor.constraint(equalTo: stack.widthAnchor),
            gatekeeperStack.centerXAnchor.constraint(equalTo: stack.centerXAnchor)
        ])
    }

    private func makeLogoImageView() -> NSImageView {
        let imageView = DynamicImageView()
        imageView.translatesAutoresizingMaskIntoConstraints = false
        imageView.imageScaling = .scaleProportionallyUpOrDown
        imageView.imageAlignment = .alignCenter
        imageView.onEffectiveAppearanceChanged = { [weak self] in
            self?.updateLogoForCurrentAppearance()
        }
        self.logoImageView = imageView
        updateLogoForCurrentAppearance()
        return imageView
    }

    private func updateLogoForCurrentAppearance() {
        guard let imageView = logoImageView else { return }
        let isDark = window.effectiveAppearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
        let logoName = isDark ? "logo_dark" : "logo"
        if let logoURL = logoResourceURL(named: logoName) ?? logoResourceURL(named: "logo") {
            imageView.image = NSImage(contentsOf: logoURL)
        }
    }

    private func logoResourceURL(named name: String) -> URL? {
        let sourceDirectoryURL = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
        let candidates = [
            Bundle.main.url(forResource: name, withExtension: "png"),
            Bundle.main.resourceURL?.appendingPathComponent("\(name).png"),
            sourceDirectoryURL.appendingPathComponent("Resources/\(name).png")
        ]

        return candidates.compactMap { $0 }.first { FileManager.default.fileExists(atPath: $0.path) }
    }

    private func repairDroppedApp(at url: URL) {
        statusLabel.stringValue = localization.string(.repairing)
        let result = appRepairService.repairAndOpen(url)

        switch result {
        case .invalidApp:
            statusLabel.stringValue = localization.string(.invalidApp)
        case .dmgDropped:
            statusLabel.stringValue = localization.string(.dmgDropped)
        case .readOnlyVolume:
            statusLabel.stringValue = localization.string(.readOnlyVolume)
        case .repairedAndOpened:
            statusLabel.stringValue = localization.string(.repairedOpening)
        case .repairFailed:
            statusLabel.stringValue = localization.string(.readOnlyFailure)
        case .openFailed:
            statusLabel.stringValue = localization.string(.repairFailed)
        }
    }

    @objc private func anywhereSwitchChanged(_ sender: NSSwitch) {
        let shouldEnableAnywhere = sender.state == .on
        statusLabel.stringValue = localization.string(shouldEnableAnywhere ? .enablingAnywhere : .restoringDefaultProtection)

        let isMacOS15OrLater = ProcessInfo.processInfo.operatingSystemVersion.majorVersion >= 15
        let result = gatekeeperService.setAnywhereEnabled(shouldEnableAnywhere)
        switch result {
        case .changed:
            stopManualSettingsRefresh()
            let state = refreshAnywhereState()
            if shouldEnableAnywhere && state != .on {
                startManualSettingsRefresh(expected: .on)
                statusLabel.stringValue = localization.string(
                    isMacOS15OrLater ? .macos15AnywhereInstruction : .openSettingsEnableAnywhereInstruction
                )
            } else {
                statusLabel.stringValue = localization.string(.waitingDrop)
            }
        case .requiresManualSettings:
            let expectedState: AnywhereState = shouldEnableAnywhere ? .on : .off
            refreshAnywhereState()
            startManualSettingsRefresh(expected: expectedState)
            if shouldEnableAnywhere && isMacOS15OrLater {
                statusLabel.stringValue = localization.string(.macos15AnywhereInstruction)
            } else {
                statusLabel.stringValue = localization.string(
                    shouldEnableAnywhere ? .openSettingsEnableAnywhereInstruction : .openSettingsDisableAnywhereInstruction
                )
            }
        }
    }

    @discardableResult
    private func refreshAnywhereState() -> AnywhereState {
        let state = gatekeeperService.currentAnywhereState()
        applyAnywhereState(state)
        return state
    }

    private func observeActivation() {
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(applicationDidBecomeActive(_:)),
            name: NSApplication.didBecomeActiveNotification,
            object: nil
        )
        DistributedNotificationCenter.default().addObserver(
            self,
            selector: #selector(themeDidChange(_:)),
            name: NSNotification.Name("AppleInterfaceThemeChangedNotification"),
            object: nil
        )
    }

    @objc private func themeDidChange(_ notification: Notification) {
        updateLogoForCurrentAppearance()
        websiteLink.updateAppearance()
        dropAreaView.needsDisplay = true
    }

    @objc private func applicationDidBecomeActive(_ notification: Notification) {
        let state = refreshAnywhereState()
        completeManualSettingsRefreshIfNeeded(currentState: state)
    }

    private func startManualSettingsRefresh(expected state: AnywhereState) {
        expectedManualSettingsState = state
        manualSettingsRefreshAttemptsRemaining = 60
        manualSettingsRefreshTimer?.invalidate()
        manualSettingsRefreshTimer = Timer.scheduledTimer(
            timeInterval: 1,
            target: self,
            selector: #selector(manualSettingsRefreshTick(_:)),
            userInfo: nil,
            repeats: true
        )
    }

    @objc private func manualSettingsRefreshTick(_ timer: Timer) {
        manualSettingsRefreshAttemptsRemaining -= 1
        let state = refreshAnywhereState()
        completeManualSettingsRefreshIfNeeded(currentState: state)

        if manualSettingsRefreshAttemptsRemaining <= 0 {
            stopManualSettingsRefresh()
        }
    }

    private func completeManualSettingsRefreshIfNeeded(currentState: AnywhereState) {
        guard let expectedManualSettingsState else {
            return
        }

        if currentState == expectedManualSettingsState {
            stopManualSettingsRefresh()
            statusLabel.stringValue = localization.string(.waitingDrop)
        }
    }

    private func stopManualSettingsRefresh() {
        manualSettingsRefreshTimer?.invalidate()
        manualSettingsRefreshTimer = nil
        expectedManualSettingsState = nil
        manualSettingsRefreshAttemptsRemaining = 0
    }

    private func applyAnywhereState(_ state: AnywhereState) {
        switch state {
        case .on:
            anywhereSwitch.state = .on
        case .off, .unknown:
            anywhereSwitch.state = .off
        }
    }
}

private final class DynamicImageView: NSImageView {
    var onEffectiveAppearanceChanged: (() -> Void)?

    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        onEffectiveAppearanceChanged?()
    }
}

private final class WebsiteLinkButton: NSButton {
    private let url: URL

    init(title: String, url: URL) {
        self.url = url
        super.init(frame: .zero)

        self.title = title
        target = self
        action = #selector(openWebsite)
        isBordered = false
        setButtonType(.momentaryChange)
        bezelStyle = .regularSquare
        imagePosition = .noImage
        focusRingType = .none
        toolTip = url.absoluteString
        setContentHuggingPriority(.required, for: .horizontal)
        setContentHuggingPriority(.required, for: .vertical)
        setAccessibilityRole(.link)
        setAccessibilityLabel(title)
        setAccessibilityHelp(url.absoluteString)
        updateAppearance()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        nil
    }

    func updateAppearance() {
        let isDark = effectiveAppearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
        let textColor = isDark ? NSColor(calibratedWhite: 0.85, alpha: 1) : NSColor.macooHex(Branding.websiteTextColorHex)
        attributedTitle = NSAttributedString(
            string: title,
            attributes: [
                .font: NSFont.systemFont(ofSize: 13),
                .foregroundColor: textColor,
                .underlineStyle: NSUnderlineStyle.single.rawValue
            ]
        )
    }

    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        updateAppearance()
    }

    override func resetCursorRects() {
        addCursorRect(bounds, cursor: .pointingHand)
    }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool {
        true
    }

    override func mouseUp(with event: NSEvent) {
        let location = convert(event.locationInWindow, from: nil)
        if bounds.contains(location) {
            openWebsite()
        }
    }

    @objc private func openWebsite() {
        NSWorkspace.shared.open(url)
    }
}

private extension NSColor {
    static func macooHex(_ hex: String) -> NSColor {
        guard hex.count == 6, let value = Int(hex, radix: 16) else {
            return .black
        }

        return NSColor(
            calibratedRed: CGFloat((value >> 16) & 0xff) / 255,
            green: CGFloat((value >> 8) & 0xff) / 255,
            blue: CGFloat(value & 0xff) / 255,
            alpha: 1
        )
    }
}
