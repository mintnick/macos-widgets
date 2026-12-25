import AppKit

/// The menu bar text: 5-hour percentage first, then weekly, each colored by its own level.
/// The warning sign means the numbers may be out of date.
struct MenuBarTitle {
    let text: NSAttributedString

    init(snapshot: UsageSnapshot?, isOutdated: Bool) {
        let font = NSFont.monospacedDigitSystemFont(
            ofSize: NSFont.menuBarFont(ofSize: 0).pointSize, weight: .semibold)
        let text = NSMutableAttributedString()

        func append(_ string: String, _ color: NSColor) {
            text.append(NSAttributedString(string: string, attributes: [.font: font, .foregroundColor: color]))
        }
        func append(_ window: UsageSnapshot.Window?) {
            append(window.map { "\($0.percentUsed)%" } ?? "–%", window?.level.color ?? .systemGray)
        }

        append(snapshot?.fiveHour)
        append(" · ", .systemGray)
        append(snapshot?.weekly)
        if isOutdated { append(" ⚠︎", .systemOrange) }
        self.text = text
    }

    /// MenuBarExtra draws plain text in the menu bar's own color, so colored text has to be
    /// a non-template image. Its colors all read on both light and dark menu bars.
    var image: NSImage {
        let text = text
        let size = text.size()
        let image = NSImage(
            size: NSSize(width: ceil(size.width), height: ceil(size.height)), flipped: false
        ) { rect in
            text.draw(in: rect)
            return true
        }
        image.isTemplate = false
        return image
    }
}

extension UsageSnapshot.Level {
    var color: NSColor {
        switch self {
        case .low: .systemGreen
        case .medium: .systemOrange
        case .high: .systemRed
        }
    }
}
