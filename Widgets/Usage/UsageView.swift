import SwiftUI
import WidgetKit

/// One row per service: its logo, then the current session and the week.
/// Clicking it opens the app's settings.
struct UsageView: View {
    let date: Date
    let reports: [UsageService: UsageReport]

    var body: some View {
        VStack(spacing: 0) {
            UsageRow(service: .claude, date: date, report: reports[.claude])
            Spacer(minLength: 0)
            UsageRow(service: .chatGPT, date: date, report: reports[.chatGPT])
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 15)
    }
}

struct UsageBackground: View {
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        colorScheme == .dark ? Color(red: 0.15, green: 0.15, blue: 0.14) : .white
    }
}

private struct UsageRow: View {
    let service: UsageService
    let date: Date
    let report: UsageReport?

    var body: some View {
        HStack(alignment: .top, spacing: 0) {
            logo
                .frame(width: 26, height: 26)
                .overlay(alignment: .bottomTrailing) {
                    // Without this, old numbers would look current.
                    if report?.errorMessage != nil {
                        Image(systemName: "exclamationmark.circle.fill")
                            .font(.system(size: 11))
                            .foregroundStyle(.white, .red)
                            .offset(x: 5, y: 5)
                            .accessibilityLabel("更新失败")
                    }
                }
                .frame(height: UsageRing.size)
            Spacer(minLength: 0)
            column("当前会话", report?.snapshot?.fiveHour)
            Spacer(minLength: 0)
            column("每周", report?.snapshot?.weekly)
        }
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder private var logo: some View {
        switch service {
        case .claude: Image("ClaudeSpark").resizable().accessibilityLabel(service.name)
        case .chatGPT: Image("ChatGPTBlossom").resizable().foregroundStyle(.primary).accessibilityLabel(service.name)
        }
    }

    private func column(_ title: String, _ window: UsageSnapshot.Window?) -> some View {
        VStack(spacing: 4) {
            UsageRing(percent: window?.percentUsed(at: date))
                .accessibilityLabel(title)
                .accessibilityValue(window.map { "\($0.percentUsed(at: date))%" } ?? "未知")
            // Keeps its line when empty, so the rings don't move.
            Text(window?.resets.map { UsageText.reset($0, at: date) } ?? " ")
                .font(.system(size: 10))
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .fixedSize()
        }
        .frame(width: UsageRing.size)
    }
}

private struct UsageRing: View {
    let percent: Int?

    static let size = 46.0
    private let lineWidth = 4.5
    private static let blue = Color(red: 0.24, green: 0.48, blue: 0.86)

    var body: some View {
        ZStack {
            Circle().stroke(.primary.opacity(0.2), lineWidth: lineWidth)
            if let percent, percent > 0 {
                Circle()
                    .trim(from: 0, to: Double(min(percent, 100)) / 100)
                    .stroke(Self.blue, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .widgetAccentable()
            }
            Text(percent.map { "\($0)%" } ?? "–%")
                .font(.system(size: 11, weight: .semibold))
                .monospacedDigit()
        }
        .padding(lineWidth / 2)
        .frame(width: Self.size, height: Self.size)
    }
}
