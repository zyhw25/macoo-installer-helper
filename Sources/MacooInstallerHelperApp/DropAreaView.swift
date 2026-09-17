import AppKit
import MacooInstallerHelperCore

@MainActor
final class DropAreaView: NSView {
    var onAppURLDropped: ((URL) -> Void)?

    private let localization: Localization
    private let titleLabel = NSTextField(labelWithString: "")
    private var isDragActive = false {
        didSet {
            titleLabel.stringValue = localization.string(isDragActive ? .dropActive : .dropIdle)
            needsDisplay = true
        }
    }

    init(localization: Localization) {
        self.localization = localization
        super.init(frame: .zero)
        wantsLayer = true
        registerForDraggedTypes([.fileURL])
        configureLabel()
    }

    required init?(coder: NSCoder) {
        nil
    }

    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        needsDisplay = true
    }

    override func draw(_ dirtyRect: NSRect) {
        super.draw(dirtyRect)

        guard let context = NSGraphicsContext.current?.cgContext else { return }

        let isDark = effectiveAppearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
        let cardRect = bounds.insetBy(dx: 4, dy: 6)
        let radius: CGFloat = 16
        let cardPath = NSBezierPath(roundedRect: cardRect, xRadius: radius, yRadius: radius)

        // 1. Ambient Aura Glow (极光微晕呼吸光)
        context.saveGState()
        let glowColor = isDark
            ? NSColor(calibratedRed: 0.0, green: 0.48, blue: 1.0, alpha: isDragActive ? 0.50 : 0.28).cgColor
            : NSColor(calibratedRed: 0.0, green: 0.48, blue: 1.0, alpha: isDragActive ? 0.35 : 0.18).cgColor
        let glowBlur: CGFloat = isDragActive ? 36 : 28
        context.setShadow(offset: CGSize(width: 0, height: -4), blur: glowBlur, color: glowColor)

        let auraFill = isDark
            ? NSColor(calibratedRed: 0.17, green: 0.18, blue: 0.23, alpha: isDragActive ? 0.85 : 0.75)
            : NSColor(calibratedRed: 0.96, green: 0.98, blue: 1.0, alpha: isDragActive ? 0.90 : 0.80)
        auraFill.setFill()
        cardPath.fill()
        context.restoreGState()

        // 2. Elevation Depth Shadow & Subtle Frosted Gradient
        context.saveGState()
        let shadowColor = isDark ? CGColor(gray: 0, alpha: 0.40) : CGColor(gray: 0, alpha: 0.10)
        context.setShadow(offset: CGSize(width: 0, height: -6), blur: 16, color: shadowColor)

        let auraGradient = isDark
            ? NSGradient(colors: [
                NSColor(calibratedRed: 0.22, green: 0.25, blue: 0.32, alpha: 0.65),
                NSColor(calibratedRed: 0.14, green: 0.15, blue: 0.20, alpha: 0.65)
            ])
            : NSGradient(colors: [
                NSColor(calibratedRed: 1.0, green: 1.0, blue: 1.0, alpha: 0.90),
                NSColor(calibratedRed: 0.92, green: 0.95, blue: 1.0, alpha: 0.65)
            ])
        auraGradient?.draw(in: cardPath, angle: -90)
        context.restoreGState()

        // 3. Luminous Accent Border
        context.saveGState()
        cardPath.lineWidth = 1.5
        let borderStroke: NSColor
        if isDragActive {
            borderStroke = NSColor.controlAccentColor
        } else if isDark {
            borderStroke = NSColor(calibratedRed: 0.25, green: 0.55, blue: 1.0, alpha: 0.45)
        } else {
            borderStroke = NSColor(calibratedRed: 0.0, green: 0.45, blue: 1.0, alpha: 0.35)
        }
        borderStroke.setStroke()
        cardPath.stroke()
        context.restoreGState()
    }

    override func draggingEntered(_ sender: NSDraggingInfo) -> NSDragOperation {
        guard readFirstFileURL(from: sender.draggingPasteboard) != nil else {
            return []
        }
        isDragActive = true
        return .copy
    }

    override func draggingExited(_ sender: NSDraggingInfo?) {
        isDragActive = false
    }

    override func draggingEnded(_ sender: NSDraggingInfo) {
        isDragActive = false
    }

    override func performDragOperation(_ sender: NSDraggingInfo) -> Bool {
        isDragActive = false
        guard let url = readFirstFileURL(from: sender.draggingPasteboard) else {
            return false
        }
        onAppURLDropped?(url)
        return true
    }

    private func configureLabel() {
        titleLabel.stringValue = localization.string(.dropIdle)
        titleLabel.font = .systemFont(ofSize: 22, weight: .semibold)
        titleLabel.textColor = .labelColor
        titleLabel.alignment = .center
        titleLabel.lineBreakMode = .byWordWrapping
        titleLabel.maximumNumberOfLines = 2
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        addSubview(titleLabel)

        NSLayoutConstraint.activate([
            titleLabel.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 24),
            titleLabel.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -24),
            titleLabel.centerYAnchor.constraint(equalTo: centerYAnchor)
        ])
    }

    private func readFirstFileURL(from pasteboard: NSPasteboard) -> URL? {
        let options: [NSPasteboard.ReadingOptionKey: Any] = [
            .urlReadingFileURLsOnly: true
        ]
        let objects = pasteboard.readObjects(forClasses: [NSURL.self], options: options)
        return objects?.compactMap { $0 as? URL }.first
    }
}
