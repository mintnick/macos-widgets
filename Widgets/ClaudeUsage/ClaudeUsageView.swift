import AppIntents
import CoreText
import SwiftUI
import WidgetKit

/// Modelled on the Claude widget for iPhone: two rings. Clicking it opens the app's settings.
struct ClaudeUsageView: View {
    let date: Date
    let report: UsageReport?

    var body: some View {
        VStack(spacing: 14) {
            header
            HStack(alignment: .top, spacing: 0) {
                column(["当前会话"], report?.snapshot?.fiveHour)
                column(["每周", "所有模型"], report?.snapshot?.weekly)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 16)
        .padding(.top, 16)
    }

    private var header: some View {
        HStack(spacing: 4) {
            Image("ClaudeSpark")
                .resizable()
                .frame(width: 14, height: 14)
            Wordmark()
                .fill(.primary)
                .frame(width: Wordmark.size.width, height: Wordmark.size.height)
                .accessibilityLabel("Claude")
            Spacer(minLength: 0)
            // Without this, old numbers would look current.
            if report?.errorMessage != nil {
                Text("更新失败")
                    .font(.system(size: 10))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .fixedSize()
            }
            Button(intent: RefreshUsageIntent()) {
                Image(systemName: "arrow.clockwise")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(.secondary)
                    // A larger target than the icon, without moving anything.
                    .padding(8)
                    .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .padding(-8)
            .padding(.leading, 2)
            .accessibilityLabel("刷新")
        }
        .frame(height: 18)
    }

    private func column(_ title: [String], _ window: UsageSnapshot.Window?) -> some View {
        VStack(spacing: 5) {
            UsageRing(percent: window?.percentUsed(at: date))
            VStack(spacing: 2.5) {
                ForEach(title, id: \.self) { Text($0) }
                if let resets = window?.resets { Text(UsageText.reset(resets, at: date)) }
            }
            .font(.system(size: 10))
            .foregroundStyle(.secondary)
            .lineLimit(1)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }
}

struct ClaudeUsageBackground: View {
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        colorScheme == .dark ? Color(red: 0.15, green: 0.15, blue: 0.14) : .white
    }
}

private struct UsageRing: View {
    let percent: Int?

    private static let blue = Color(red: 0.24, green: 0.48, blue: 0.86)

    var body: some View {
        ZStack {
            Circle().stroke(.primary.opacity(0.2), lineWidth: 4)
            if let percent, percent > 0 {
                Circle()
                    .trim(from: 0, to: Double(min(percent, 100)) / 100)
                    .stroke(Self.blue, style: StrokeStyle(lineWidth: 4, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .widgetAccentable()
            }
            Text(percent.map { "\($0)%" } ?? "–%")
                .font(.system(size: 10, weight: .semibold))
                .monospacedDigit()
                // Dims while the refresh button is working.
                .invalidatableContent()
        }
        .padding(2)
        .frame(width: 48, height: 48)
    }
}

/// "Claude" in the typeface of the installed Claude app, or New York without it. Drawn as an outline,
/// because the system process that draws widgets can't use a font loaded here.
private struct Wordmark: Shape {
    static let size = outline.boundingRect.size

    func path(in rect: CGRect) -> Path {
        Self.outline.offsetBy(dx: rect.minX, dy: rect.minY)
    }

    private static let outline: Path = {
        let font = makeFont()
        let line = CTLineCreateWithAttributedString(
            NSAttributedString(string: "Claude", attributes: [.font: font]))
        let path = CGMutablePath()
        for run in CTLineGetGlyphRuns(line) as! [CTRun] {
            for index in 0..<CTRunGetGlyphCount(run) {
                var glyph = CGGlyph()
                var position = CGPoint.zero
                CTRunGetGlyphs(run, CFRange(location: index, length: 1), &glyph)
                CTRunGetPositions(run, CFRange(location: index, length: 1), &position)
                if let shape = CTFontCreatePathForGlyph(font, glyph, nil) {
                    path.addPath(shape, transform: CGAffineTransform(translationX: position.x, y: position.y))
                }
            }
        }
        // Glyphs are drawn upwards from the baseline.
        let bounds = path.boundingBoxOfPath
        return Path(path).applying(
            CGAffineTransform(a: 1, b: 0, c: 0, d: -1, tx: -bounds.minX, ty: bounds.maxY))
    }()

    private static func makeFont() -> CTFont {
        let size = 14.0
        let file = URL(
            filePath: "/Applications/Claude.app/Contents/Resources/fonts/AnthropicSerif-Romans-Variable-25x258.ttf")
        if let descriptors = CTFontManagerCreateFontDescriptorsFromURL(file as CFURL) as? [CTFontDescriptor],
           let descriptor = descriptors.first {
            let weightAxis = 0x7767_6874 // "wght"
            return CTFontCreateWithFontDescriptor(
                CTFontDescriptorCreateCopyWithVariation(descriptor, weightAxis as CFNumber, 500), size, nil)
        }
        let system = NSFont.systemFont(ofSize: size, weight: .medium)
        return system.fontDescriptor.withDesign(.serif).flatMap { NSFont(descriptor: $0, size: size) } ?? system
    }
}
