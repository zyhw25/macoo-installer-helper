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
    private let anywhereSwitch = MacooSwitch(tintColor: .macooHex(Branding.anywhereSwitchTintHex))
    private let websiteLink = WebsiteLinkButton(
        title: Branding.websiteDisplayName,
        url: Branding.websiteURL,
        textColor: .macooHex(Branding.websiteTextColorHex)
    )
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
            contentRect: NSRect(x: 0, y: 0, width: 520, height: 440),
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
        contentView.translatesAutoresizingMaskIntoConstraints = false
        window.contentView = contentView

        let stack = NSStackView()
        stack.orientation = .vertical
        stack.alignment = .centerX
        stack.spacing = 18
        stack.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(stack)

        let logoImageView = makeLogoImageView()
        stack.addArrangedSubview(logoImageView)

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
            stack.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 28),
            stack.bottomAnchor.constraint(lessThanOrEqualTo: contentView.bottomAnchor, constant: -28),

            logoImageView.widthAnchor.constraint(equalToConstant: 230),
            logoImageView.heightAnchor.constraint(equalToConstant: 96),
            dropAreaView.widthAnchor.constraint(equalTo: stack.widthAnchor),
            dropAreaView.heightAnchor.constraint(equalToConstant: 165),
            statusLabel.widthAnchor.constraint(equalTo: stack.widthAnchor),
            gatekeeperStack.centerXAnchor.constraint(equalTo: stack.centerXAnchor)
        ])
    }

    private func makeLogoImageView() -> NSImageView {
        let imageView = NSImageView()
        imageView.translatesAutoresizingMaskIntoConstraints = false
        if let logoURL = logoResourceURL() {
            imageView.image = NSImage(contentsOf: logoURL)
        }
        imageView.imageScaling = .scaleProportionallyUpOrDown
        imageView.imageAlignment = .alignCenter
        imageView.wantsLayer = true
        imageView.layer?.cornerRadius = 8
        imageView.layer?.masksToBounds = true
        return imageView
    }

    private func logoResourceURL() -> URL? {
        let sourceDirectoryURL = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
        let candidates = [
            Bundle.main.url(forResource: "logo", withExtension: "png"),
            Bundle.main.resourceURL?.appendingPathComponent("logo.png"),
            sourceDirectoryURL.appendingPathComponent("Resources/logo.png")
        ]

        return candidates.compactMap { $0 }.first { FileManager.default.fileExists(atPath: $0.path) }
    }

    private func repairDroppedApp(at url: URL) {
        statusLabel.stringValue = localization.string(.repairing)
        let result = appRepairService.repairAndOpen(url)

        switch result {
        case .invalidApp:
            statusLabel.stringValue = localization.string(.invalidApp)
        case .repairedAndOpened:
            statusLabel.stringValue = localization.string(.repairedOpening)
        case .repairFailed:
            statusLabel.stringValue = localization.string(.readOnlyFailure)
        case .openFailed:
            statusLabel.stringValue = localization.string(.repairFailed)
        }
    }

    @objc private func anywhereSwitchChanged(_ sender: MacooSwitch) {
        let shouldEnableAnywhere = sender.state == .on
        statusLabel.stringValue = localization.string(shouldEnableAnywhere ? .enablingAnywhere : .restoringDefaultProtection)

        let result = gatekeeperService.setAnywhereEnabled(shouldEnableAnywhere)
        switch result {
        case .changed:
            stopManualSettingsRefresh()
            let state = refreshAnywhereState()
            if shouldEnableAnywhere && state != .on {
                startManualSettingsRefresh(expected: .on)
                statusLabel.stringValue = localization.string(.openSettingsEnableAnywhereInstruction)
            } else {
                statusLabel.stringValue = localization.string(.waitingDrop)
            }
        case .requiresManualSettings:
            let expectedState: AnywhereState = shouldEnableAnywhere ? .on : .off
            refreshAnywhereState()
            startManualSettingsRefresh(expected: expectedState)
            statusLabel.stringValue = localization.string(
                shouldEnableAnywhere ? .openSettingsEnableAnywhereInstruction : .openSettingsDisableAnywhereInstruction
            )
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
        case .off:
            anywhereSwitch.state = .off
        case .unknown:
            anywhereSwitch.state = .off
        }
    }
}

private final class MacooSwitch: NSControl {
    var state: NSControl.StateValue = .off {
        didSet {
            needsDisplay = true
            setAccessibilityValue(state == .on ? "1" : "0")
        }
    }

    private let tintColor: NSColor

    init(tintColor: NSColor) {
        self.tintColor = tintColor
        super.init(frame: .zero)

        setContentHuggingPriority(.required, for: .horizontal)
        setContentHuggingPriority(.required, for: .vertical)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        nil
    }

    override var intrinsicContentSize: NSSize {
        NSSize(width: 52, height: 28)
    }

    override func draw(_ dirtyRect: NSRect) {
        let trackRect = bounds.insetBy(dx: 1, dy: 3)
        let trackPath = NSBezierPath(
            roundedRect: trackRect,
            xRadius: trackRect.height / 2,
            yRadius: trackRect.height / 2
        )
        (state == .on ? tintColor : NSColor(calibratedWhite: 0.86, alpha: 1)).setFill()
        trackPath.fill()

        let knobSize = trackRect.height - 4
        let knobX = state == .on
            ? trackRect.maxX - knobSize - 2
            : trackRect.minX + 2
        let knobRect = NSRect(
            x: knobX,
            y: trackRect.midY - knobSize / 2,
            width: knobSize,
            height: knobSize
        )

        NSGraphicsContext.saveGraphicsState()
        let shadow = NSShadow()
        shadow.shadowOffset = NSSize(width: 0, height: -1)
        shadow.shadowBlurRadius = 2
        shadow.shadowColor = NSColor.black.withAlphaComponent(0.22)
        shadow.set()
        NSColor.white.setFill()
        NSBezierPath(ovalIn: knobRect).fill()
        NSGraphicsContext.restoreGraphicsState()
    }

    override func resetCursorRects() {
        addCursorRect(bounds, cursor: .pointingHand)
    }

    override var acceptsFirstResponder: Bool {
        true
    }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool {
        true
    }

    override func mouseDown(with event: NSEvent) {
        toggle()
    }

    override func keyDown(with event: NSEvent) {
        if event.keyCode == 36 || event.keyCode == 49 {
            toggle()
        } else {
            super.keyDown(with: event)
        }
    }

    private func toggle() {
        state = state == .on ? .off : .on
        setAccessibilityValue(state == .on ? "1" : "0")
        sendAction(action, to: target)
    }
}

private final class WebsiteLinkButton: NSButton {
    private let url: URL

    init(title: String, url: URL, textColor: NSColor) {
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

        attributedTitle = NSAttributedString(
            string: title,
            attributes: [
                .font: NSFont.systemFont(ofSize: 13),
                .foregroundColor: textColor
            ]
        )
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        nil
    }

    override func resetCursorRects() {
        addCursorRect(bounds, cursor: .pointingHand)
    }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool {
        true
    }

    override func mouseDown(with event: NSEvent) {
        highlight(true)
        openWebsite()
        highlight(false)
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
