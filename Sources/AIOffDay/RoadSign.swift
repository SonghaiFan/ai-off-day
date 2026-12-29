import SwiftUI

let signBlue = Color(red: 6/255, green: 73/255, blue: 180/255)

/// At menu bar sizes the letters and inset border disappear. A template glyph
/// lets macOS select its own foreground for the wallpaper and selected state.
enum RoadSign {
    enum State: CaseIterable { case available, off, paused }

    static func template(_ state: State) -> NSImage {
        let icon = NSImage(size: NSSize(width: 20, height: 18), flipped: true) { _ in
            let head = NSBezierPath()
            head.move(to: .init(x: 8, y: 16.5))
            head.line(to: .init(x: 8, y: 14))
            head.line(to: .init(x: 5, y: 14))
            head.line(to: .init(x: 5, y: 10.8))
            head.line(to: .init(x: 2.7, y: 10.8))
            head.line(to: .init(x: 5, y: 7.4))
            head.curve(to: .init(x: 11, y: 1.5), controlPoint1: .init(x: 5, y: 4), controlPoint2: .init(x: 7.5, y: 1.5))
            head.curve(to: .init(x: 17, y: 7), controlPoint1: .init(x: 14.5, y: 1.5), controlPoint2: .init(x: 17, y: 3.6))
            head.curve(to: .init(x: 14, y: 14), controlPoint1: .init(x: 17, y: 10.5), controlPoint2: .init(x: 14, y: 10.8))
            head.line(to: .init(x: 14, y: 16.5))
            head.lineCapStyle = .round
            head.lineJoinStyle = .round
            head.lineWidth = 1.55
            NSColor.black.setStroke()
            head.stroke()
            if state == .off {
                let slash = NSBezierPath()
                slash.move(to: .init(x: 1.5, y: 2.6))
                slash.line(to: .init(x: 18.5, y: 15.4))
                slash.lineWidth = 2
                slash.lineCapStyle = .round
                slash.stroke()
            } else if state == .paused {
                NSColor.black.setFill()
                for x in [8.5, 11.5] { NSRect(x: x, y: 5.6, width: 1.7, height: 4.8).fill() }
            }
            return true
        }
        icon.isTemplate = true
        icon.accessibilityDescription = "AI off day"
        return icon
    }

    static let artwork: NSImage = {
        var url = Bundle.main.url(forResource: "RoadSign", withExtension: "svg")
        #if DEBUG
        url = url ?? URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
                .deletingLastPathComponent().appendingPathComponent(".github/brand/icon.svg")
        #endif
        return url.flatMap { NSImage(contentsOf: $0) } ?? template(.off)
    }()
}

struct SignMark: View {
    var body: some View {
        Image(nsImage: RoadSign.artwork).resizable().aspectRatio(1, contentMode: .fit)
            .accessibilityHidden(true)
    }
}
