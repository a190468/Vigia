import AppKit

/// Ícones monocromáticos da barra de menus. São imagens "template": o macOS escolhe
/// preto ou branco conforme a barra, então o estado é indicado só pela forma.
enum StatusIcon {
    static func image(for status: OverallStatus) -> NSImage {
        let image = NSImage(size: NSSize(width: 18, height: 18), flipped: false) { _ in
            NSColor.black.set()
            switch status {
            case .inactive, .pending:
                drawRadar()
            case .healthy:
                drawRadar()
                drawCheckBadge()
            case .failed:
                drawAlert()
            }
            return true
        }
        image.isTemplate = true
        return image
    }

    private static let center = NSPoint(x: 9, y: 9)

    private static func circle(_ center: NSPoint, _ radius: CGFloat) -> NSBezierPath {
        NSBezierPath(ovalIn: NSRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2))
    }

    private static func drawRadar() {
        for radius in [7.25, 3.75] as [CGFloat] {
            let ring = circle(center, radius)
            ring.lineWidth = radius > 5 ? 1.5 : 1.1
            ring.stroke()
        }
        let sweep = NSBezierPath()
        sweep.move(to: center)
        sweep.line(to: NSPoint(x: 13.9, y: 13.9))
        sweep.lineWidth = 1.5
        sweep.lineCapStyle = .round
        sweep.stroke()
        circle(center, 1.3).fill()
    }

    /// Radar com um selo de confirmação no canto inferior direito.
    private static func drawCheckBadge() {
        let badge = NSPoint(x: 13, y: 5)
        erase { circle(badge, 5.6).fill() }
        circle(badge, 4.6).fill()
        erase {
            let check = NSBezierPath()
            check.move(to: NSPoint(x: badge.x - 2.1, y: badge.y - 0.1))
            check.line(to: NSPoint(x: badge.x - 0.6, y: badge.y - 1.7))
            check.line(to: NSPoint(x: badge.x + 2.1, y: badge.y + 1.6))
            check.lineWidth = 1.4
            check.lineCapStyle = .round
            check.lineJoinStyle = .round
            check.stroke()
        }
    }

    /// Disco cheio com um ponto de exclamação vazado.
    private static func drawAlert() {
        circle(center, 8).fill()
        erase {
            NSBezierPath(roundedRect: NSRect(x: 8, y: 7.4, width: 2, height: 6.4), xRadius: 1, yRadius: 1).fill()
            circle(NSPoint(x: 9, y: 5), 1.2).fill()
        }
    }

    private static func erase(_ draw: () -> Void) {
        guard let context = NSGraphicsContext.current else { return }
        context.saveGraphicsState()
        context.compositingOperation = .destinationOut
        draw()
        context.restoreGraphicsState()
    }
}
