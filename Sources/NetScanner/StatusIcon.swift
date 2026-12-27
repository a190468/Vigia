import AppKit

/// Ícones monocromáticos da barra de menus. São imagens "template": o macOS escolhe
/// preto ou branco conforme a barra, então o estado é indicado só pela forma.
enum StatusIcon {
    static func image(for status: OverallStatus) -> NSImage {
        let image = NSImage(size: NSSize(width: 18, height: 18), flipped: false) { _ in
            NSColor.black.set()
            switch status {
            case .inactive, .pending:
                drawPorthole()
            case .healthy:
                drawPorthole()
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

    /// Escotilha de navio: aro com duas ondas do mar.
    private static func drawPorthole() {
        let ring = circle(center, 7.25)
        ring.lineWidth = 1.6
        ring.stroke()

        let waves = NSBezierPath()
        waves.move(to: NSPoint(x: 4.6, y: 10.8))
        waves.curve(to: NSPoint(x: 7.9, y: 11), controlPoint1: NSPoint(x: 5.7, y: 11.9), controlPoint2: NSPoint(x: 6.8, y: 11.9))
        waves.curve(to: NSPoint(x: 11.3, y: 10.7), controlPoint1: NSPoint(x: 9, y: 10.1), controlPoint2: NSPoint(x: 10.2, y: 9.8))
        waves.curve(to: NSPoint(x: 13.4, y: 11.4), controlPoint1: NSPoint(x: 12.4, y: 11.6), controlPoint2: NSPoint(x: 12.8, y: 11.6))
        waves.move(to: NSPoint(x: 4.4, y: 7.2))
        waves.curve(to: NSPoint(x: 7.7, y: 7.4), controlPoint1: NSPoint(x: 5.5, y: 8.3), controlPoint2: NSPoint(x: 6.6, y: 8.3))
        waves.curve(to: NSPoint(x: 11.1, y: 7.1), controlPoint1: NSPoint(x: 8.8, y: 6.5), controlPoint2: NSPoint(x: 10, y: 6.2))
        waves.curve(to: NSPoint(x: 13.6, y: 7.7), controlPoint1: NSPoint(x: 12.2, y: 8), controlPoint2: NSPoint(x: 13, y: 8))
        waves.lineWidth = 1.4
        waves.lineCapStyle = .round
        waves.stroke()
    }

    /// Escotilha com um selo de confirmação no canto inferior direito.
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
