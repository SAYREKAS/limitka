import AppKit
import LimitkaCore

/// Two small bars: the 5-hour window above the week. They have the colour of the
/// menu bar text, like the system icons; an overshoot is red and headroom is green.
enum MenuBarIcon {
    static func image(_ paces: [Pace?]) -> NSImage {
        let size = NSSize(width: 24, height: 13)
        let image = NSImage(size: size, flipped: true) { _ in
            for (row, pace) in paces.enumerated() {
                draw(pace, in: NSRect(x: 0, y: CGFloat(row) * 8, width: size.width, height: 5))
            }
            return true
        }
        image.isTemplate = false
        return image
    }

    private static func draw(_ pace: Pace?, in rect: NSRect) {
        NSGraphicsContext.saveGraphicsState()
        defer { NSGraphicsContext.restoreGraphicsState() }
        NSBezierPath(roundedRect: rect, xRadius: 2.5, yRadius: 2.5).addClip()
        NSColor.labelColor.withAlphaComponent(0.25).setFill()
        rect.fill(using: .sourceOver)
        guard let pace else { return }

        // One cell per half point.
        var cells = pace.cells(count: Int(rect.width * 2))
        // A small difference would be a hairline, so it gets at least two points.
        for style in [CellStyle.over, .headroom] {
            if let end = cells.lastIndex(of: style) {
                for i in max(0, end - 3)...end { cells[i] = style }
            }
        }
        for (i, style) in cells.enumerated() {
            switch style {
            case .used: NSColor.labelColor.setFill()
            case .over: NSColor.systemRed.setFill()
            case .headroom: NSColor.systemGreen.setFill()
            case .empty: continue
            }
            NSRect(x: rect.minX + CGFloat(i) / 2, y: rect.minY, width: 0.5, height: rect.height)
                .fill(using: .sourceOver)
        }
    }
}
