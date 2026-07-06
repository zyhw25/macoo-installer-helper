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

    override func draw(_ dirtyRect: NSRect) {
        super.draw(dirtyRect)

        let radius: CGFloat = 8
        let bounds = bounds.insetBy(dx: 1, dy: 1)
        let path = NSBezierPath(roundedRect: bounds, xRadius: radius, yRadius: radius)
        (isDragActive ? NSColor.controlAccentColor.withAlphaComponent(0.12) : NSColor.controlBackgroundColor).setFill()
        path.fill()

        let dashPattern: [CGFloat] = [7, 5]
        path.setLineDash(dashPattern, count: dashPattern.count, phase: 0)
        path.lineWidth = 2
        (isDragActive ? NSColor.controlAccentColor : NSColor.separatorColor).setStroke()
        path.stroke()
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
