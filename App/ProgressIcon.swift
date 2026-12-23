import AppKit

enum IconStyle: String, CaseIterable {
    case pie, ring, bar

    var label: String { rawValue.capitalized }
}

enum ProgressIcon {
    /// Added to the small gap macOS leaves between an icon and its text, which looks cramped on its own.
    private static let textGap = 3.0
    /// macOS leaves 1 point more after the text than before the icon. This evens them out.
    private static let leadingSpace = 1.0

    /// Draws the icon with `fraction` of it filled in. The filled part is the time left.
    /// Every style touches both sides of its frame, so the gap before the text is always the same.
    static func image(_ style: IconStyle, fraction: Double, hasText: Bool = false) -> NSImage {
        let icon = style == .bar ? NSSize(width: 30, height: 15) : NSSize(width: 15, height: 15)
        let size = NSSize(width: icon.width + (hasText ? leadingSpace + textGap : 0), height: icon.height)
        // Keeps a visible sliver until the time is really up.
        let fraction = fraction > 0 ? max(fraction, 0.06) : 0
        let image = NSImage(size: size, flipped: false) { _ in
            let rect = NSRect(origin: NSPoint(x: hasText ? leadingSpace : 0, y: 0), size: icon)
            NSColor.black.set()
            switch style {
            case .pie: drawPie(in: rect, fraction)
            case .ring: drawRing(in: rect, fraction)
            case .bar: drawBar(in: rect, fraction)
            }
            return true
        }
        // A template image lets macOS pick black or white to suit the menu bar.
        image.isTemplate = true
        return image
    }

    private static func drawPie(in rect: NSRect, _ fraction: Double) {
        let outline = NSBezierPath(ovalIn: rect.insetBy(dx: 0.75, dy: 0.75))
        outline.lineWidth = 1.5
        outline.stroke()
        guard fraction > 0 else { return }
        let center = NSPoint(x: rect.midX, y: rect.midY)
        let slice = NSBezierPath()
        slice.move(to: center)
        addArc(to: slice, center: center, radius: 4.75, fraction)
        slice.close()
        slice.fill()
    }

    private static func drawRing(in rect: NSRect, _ fraction: Double) {
        let track = NSBezierPath(ovalIn: rect.insetBy(dx: 1.5, dy: 1.5))
        track.lineWidth = 3
        NSColor.black.withAlphaComponent(0.3).setStroke()
        track.stroke()
        guard fraction > 0 else { return }
        let arc = NSBezierPath()
        addArc(to: arc, center: NSPoint(x: rect.midX, y: rect.midY), radius: rect.width / 2 - 1.5, fraction)
        arc.lineWidth = 3
        NSColor.black.setStroke()
        arc.stroke()
    }

    private static func drawBar(in rect: NSRect, _ fraction: Double) {
        let frame = rect.insetBy(dx: 0.75, dy: 3.25)
        let outline = NSBezierPath(roundedRect: frame, xRadius: frame.height / 2, yRadius: frame.height / 2)
        outline.lineWidth = 1.5
        outline.stroke()
        guard fraction > 0 else { return }
        let inner = frame.insetBy(dx: 2, dy: 2)
        // Clip to the rounded shape so a nearly empty bar still fits inside it.
        NSBezierPath(roundedRect: inner, xRadius: inner.height / 2, yRadius: inner.height / 2).addClip()
        NSRect(x: inner.minX, y: inner.minY, width: inner.width * fraction, height: inner.height).fill()
    }

    /// The gap opens clockwise from 12 o'clock, like a clock hand sweeping time away.
    private static func addArc(to path: NSBezierPath, center: NSPoint, radius: Double, _ fraction: Double) {
        path.appendArc(withCenter: center, radius: radius, startAngle: 90, endAngle: 90 + 360 * fraction)
    }
}
