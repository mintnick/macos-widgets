import SwiftUI

/// A 24-hour dial in New York time, noon at the top, with the countdown below.
struct USMarketView: View {
    let date: Date
    let schedule: MarketSchedule

    var body: some View {
        let day = MarketDay(containing: date)
        let period = schedule.period(at: date)
        let time = MarketDay.newYork.dateComponents([.hour, .minute], from: date)

        VStack(spacing: 6) {
            MarketDial(
                segments: schedule.segments(on: day),
                current: period.session,
                minute: (time.hour ?? 0) * 60 + (time.minute ?? 0))
                .aspectRatio(1, contentMode: .fit)
            HStack(spacing: 6) {
                Text(period.session.name)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(period.session.color)
                Text(timerInterval: period.start...period.end, countsDown: true)
                    .font(.system(size: 18, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .multilineTextAlignment(.trailing)
                    .frame(maxWidth: .infinity, alignment: .trailing)
            }
            .lineLimit(1)
            .padding(.horizontal, 6)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 11)
    }
}

private struct MarketDial: View {
    let segments: [MarketSchedule.Segment]
    let current: MarketSession
    let minute: Int

    private static let ringWidth = 13.0

    var body: some View {
        GeometryReader { proxy in
            let radius = min(proxy.size.width, proxy.size.height) / 2
            let center = CGPoint(x: proxy.size.width / 2, y: proxy.size.height / 2)
            let ring = radius - Self.ringWidth / 2

            ZStack {
                ForEach(segments, id: \.minutes.lowerBound) { segment in
                    Path { path in
                        // A thin gap keeps neighbours apart when the desktop removes colour.
                        path.addArc(
                            center: center, radius: ring,
                            startAngle: angle(segment.minutes.lowerBound) + .degrees(1),
                            endAngle: angle(segment.minutes.upperBound) - .degrees(1),
                            clockwise: false)
                    }
                    .stroke(segment.session.color, lineWidth: Self.ringWidth)
                    // By session, not time: overnight is in two parts, either side of midnight.
                    .opacity(segment.session == current ? 1 : 0.5)
                }
                ForEach([0, 6, 12, 18], id: \.self) { hour in
                    Text("\(hour)")
                        .font(.system(size: 9, weight: .medium, design: .rounded))
                        .foregroundStyle(.secondary)
                        .position(point(from: center, radius: radius - Self.ringWidth - 8, at: angle(hour * 60)))
                }
                Path { path in
                    path.move(to: center)
                    path.addLine(to: point(from: center, radius: radius - 2, at: angle(minute)))
                }
                .stroke(.primary, style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
                Circle()
                    .fill(.primary)
                    .frame(width: 8, height: 8)
                    .position(center)
            }
        }
    }

    /// Clockwise from 0° at the right; noon is at the top.
    private func angle(_ minute: Int) -> Angle {
        .degrees(Double(minute) / 1440 * 360 + 90)
    }

    private func point(from center: CGPoint, radius: Double, at angle: Angle) -> CGPoint {
        CGPoint(x: center.x + radius * cos(angle.radians), y: center.y + radius * sin(angle.radians))
    }
}

private extension MarketSession {
    var name: String {
        switch self {
        case .overnight: "夜盘"
        case .preMarket: "盘前"
        case .regular: "盘中"
        case .afterHours: "盘后"
        case .closed: "休市"
        }
    }

    var color: Color {
        switch self {
        case .overnight: .indigo
        case .preMarket: .orange
        case .regular: .green
        case .afterHours: .cyan
        case .closed: .gray
        }
    }
}
