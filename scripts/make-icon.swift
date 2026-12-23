// Draws the app icon in every size: make-icon.swift OUTPUT.iconset
import AppKit

func color(_ hex: Int) -> NSColor {
    NSColor(srgbRed: CGFloat(hex >> 16 & 255) / 255, green: CGFloat(hex >> 8 & 255) / 255,
            blue: CGFloat(hex & 255) / 255, alpha: 1)
}

/// The design uses a 1024-point canvas with the standard macOS icon margins.
func draw() {
    let body = NSRect(x: 100, y: 100, width: 824, height: 824)
    let shape = NSBezierPath(roundedRect: body, xRadius: 186, yRadius: 186)
    NSGradient(starting: color(0x2B3350), ending: color(0x141826))!.draw(in: shape, angle: -90)

    // Both bars from the menu: over pace above, headroom below.
    let bars: [[(CGFloat, NSColor)]] = [
        [(0.62, color(0xFF453A)), (0.42, color(0x409CFF))],
        [(0.78, color(0x32D74B)), (0.35, color(0x409CFF))],
    ]
    for (row, parts) in bars.enumerated() {
        let track = NSRect(x: 230, y: 552 - CGFloat(row) * 200, width: 564, height: 120)
        NSGraphicsContext.saveGraphicsState()
        NSBezierPath(roundedRect: track, xRadius: 60, yRadius: 60).addClip()
        color(0x3D4663).setFill()
        track.fill()
        for (width, fill) in parts {
            fill.setFill()
            NSRect(x: track.minX, y: track.minY, width: track.width * width, height: track.height).fill()
        }
        NSGraphicsContext.restoreGraphicsState()
    }
}

let output = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)
try FileManager.default.createDirectory(at: output, withIntermediateDirectories: true)
for points in [16, 32, 128, 256, 512] {
    for scale in [1, 2] {
        let pixels = points * scale
        let bitmap = NSBitmapImageRep(
            bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: pixels, bitsPerSample: 8,
            samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
            bytesPerRow: 0, bitsPerPixel: 0)!
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
        let transform = NSAffineTransform()
        transform.scale(by: CGFloat(pixels) / 1024)
        transform.concat()
        draw()
        let suffix = scale == 2 ? "@2x" : ""
        try bitmap.representation(using: .png, properties: [:])!
            .write(to: output.appendingPathComponent("icon_\(points)x\(points)\(suffix).png"))
    }
}
