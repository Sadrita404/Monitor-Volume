import AppKit

// MARK: - On-screen level indicator

final class LevelHUD {
    private let panel: NSPanel
    private let icon = NSImageView(frame: NSRect(x: 16, y: 14, width: 28, height: 24))
    private let bar = NSView(frame: NSRect(x: 56, y: 23, width: 148, height: 6))
    private let fill = NSView(frame: NSRect(x: 0, y: 0, width: 0, height: 6))
    private let label = NSTextField(labelWithString: "")
    private var hideWork: DispatchWorkItem?

    init() {
        let frame = NSRect(x: 0, y: 0, width: 260, height: 52)
        panel = NSPanel(contentRect: frame, styleMask: [.borderless, .nonactivatingPanel],
                        backing: .buffered, defer: false)
        panel.level = .statusBar
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.ignoresMouseEvents = true
        panel.hidesOnDeactivate = false
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]

        let background = NSVisualEffectView(frame: frame)
        background.material = .hudWindow
        background.state = .active
        background.appearance = NSAppearance(named: .vibrantDark)
        background.wantsLayer = true
        background.layer?.cornerRadius = 14
        background.layer?.masksToBounds = true

        for view in [bar, fill] {
            view.wantsLayer = true
            view.layer?.cornerRadius = 3
        }
        bar.layer?.backgroundColor = NSColor(white: 1, alpha: 0.2).cgColor
        fill.layer?.backgroundColor = NSColor.white.cgColor
        bar.addSubview(fill)

        icon.contentTintColor = .white
        label.frame = NSRect(x: 208, y: 17, width: 40, height: 18)
        label.alignment = .right
        label.font = .monospacedDigitSystemFont(ofSize: 13, weight: .medium)
        label.textColor = .white

        background.addSubview(icon)
        background.addSubview(bar)
        background.addSubview(label)
        panel.contentView = background
    }

    func show(volume: Double, muted: Bool) {
        let shown = muted ? 0 : volume
        icon.image = NSImage(systemSymbolName: shown == 0 ? "speaker.slash.fill" : "speaker.wave.2.fill",
                             accessibilityDescription: "Volume")
        fill.frame.size.width = bar.frame.width * CGFloat(shown / 100)
        label.stringValue = "\(Int(shown.rounded()))%"

        let mouse = NSEvent.mouseLocation
        if let screen = NSScreen.screens.first(where: { $0.frame.contains(mouse) }) ?? NSScreen.main {
            let area = screen.visibleFrame
            panel.setFrameOrigin(NSPoint(x: area.midX - panel.frame.width / 2, y: area.minY + 90))
        }
        panel.alphaValue = 1
        panel.orderFrontRegardless()

        hideWork?.cancel()
        let work = DispatchWorkItem { [weak self] in self?.panel.orderOut(nil) }
        hideWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2, execute: work)
    }
}
