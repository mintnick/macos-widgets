import SwiftUI

/// A 24-hour neon dial in New York time, noon at the top, with the countdown below.
/// Always dark, whatever the system appearance.
struct USMarketView: View {
    static let background = LinearGradient(
        colors: [Color(red: 0.07, green: 0.07, blue: 0.12), Color(red: 0.02, green: 0.02, blue: 0.05)],
        startPoint: .top, endPoint: .bottom)

    let date: Date
    let schedule: MarketSchedule

    var body: some View {
        let day = MarketDay(containing: date)
        let period = schedule.period(at: date)
        let time = MarketDay.newYork.dateComponents([.hour, .minute], from: date)
        let neon = period.session.neon

        VStack(spacing: 7) {
            MarketDial(
                segments: schedule.segments(on: day),
                current: period.session,
                minute: (time.hour ?? 0) * 60 + (time.minute ?? 0))
                .aspectRatio(1, contentMode: .fit)
            HStack(spacing: 6) {
                Text(period.session.name)
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .foregroundStyle(neon.mix(with: .white, by: 0.25))
                    .glow(neon)
                Text(timerInterval: period.start...period.end, countsDown: true)
                    .font(.system(size: 18, weight: .medium, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(neon.mix(with: .white, by: 0.8))
                    .glow(neon)
                    .multilineTextAlignment(.trailing)
                    .frame(maxWidth: .infinity, alignment: .trailing)
            }
            .lineLimit(1)
            .padding(.horizontal, 6)
        }
        .padding(.horizontal, 12)
        .padding(.top, 10)
        .padding(.bottom, 9)
        .environment(\.colorScheme, .dark)
    }
}

private struct MarketDial: View {
    let segments: [MarketSchedule.Segment]
    let current: MarketSession
    let minute: Int

    private static let ringWidth = 26.0

    var body: some View {
        GeometryReader { proxy in
            let radius = min(proxy.size.width, proxy.size.height) / 2
            let center = CGPoint(x: proxy.size.width / 2, y: proxy.size.height / 2)
            let ring = radius - Self.ringWidth / 2

            ZStack {
                ForEach(segments, id: \.minutes.lowerBound) { segment in
                    // By session, not time: overnight is in two parts, either side of midnight.
                    NeonTube(color: segment.session.neon, isLit: segment.session == current, width: Self.ringWidth) {
                        arc(segment.minutes, center: center, radius: ring)
                    }
                }
                ForEach([0, 6, 12, 18], id: \.self) { hour in
                    Text("\(hour)")
                        .font(.system(size: 8, weight: .semibold, design: .rounded))
                        .foregroundStyle(.white.opacity(0.5))
                        .position(point(from: center, radius: radius - Self.ringWidth - 7, at: angle(hour * 60)))
                }
                hand(center: center, radius: radius)
            }
        }
    }

    private func hand(center: CGPoint, radius: Double) -> some View {
        ZStack {
            Path { path in
                path.move(to: center)
                path.addLine(to: point(from: center, radius: radius - 3, at: angle(minute)))
            }
            .stroke(.white, style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
            Circle()
                .fill(.white)
                .frame(width: 7, height: 7)
                .position(center)
        }
        // A dark edge keeps the hand readable over a lit tube.
        .shadow(color: .black.opacity(0.7), radius: 1)
        .glow(current.neon)
    }

    private func arc(_ minutes: Range<Int>, center: CGPoint, radius: Double) -> Path {
        Path { path in
            path.addArc(
                center: center, radius: radius,
                startAngle: angle(minutes.lowerBound) + .degrees(1.6),
                endAngle: angle(minutes.upperBound) - .degrees(1.6),
                clockwise: false)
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

/// A strip light: a coloured body that gets brighter towards a white-hot middle, and a halo when lit.
private struct NeonTube: View {
    let color: Color
    let isLit: Bool
    let width: Double
    let path: () -> Path

    var body: some View {
        ZStack {
            if isLit {
                path().stroke(color, lineWidth: width).blur(radius: 7).opacity(0.9)
            }
            path().stroke(color.mix(with: .black, by: 0.35), lineWidth: width)
            path().stroke(color, lineWidth: width * 0.68).blur(radius: 1.5)
            path().stroke(color.mix(with: .white, by: 0.45), lineWidth: width * 0.3).blur(radius: 1.5)
            if isLit {
                path().stroke(.white, lineWidth: width * 0.12).blur(radius: 0.8)
            }
        }
        .opacity(isLit ? 1 : 0.38)
    }
}

private extension View {
    func glow(_ color: Color) -> some View {
        shadow(color: color.opacity(0.9), radius: 2).shadow(color: color.opacity(0.6), radius: 6)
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

    var neon: Color {
        switch self {
        case .overnight: Color(red: 0.60, green: 0.25, blue: 1.00)
        case .preMarket: Color(red: 1.00, green: 0.48, blue: 0.05)
        case .regular: Color(red: 0.10, green: 1.00, blue: 0.45)
        case .afterHours: Color(red: 0.00, green: 0.78, blue: 1.00)
        case .closed: Color(red: 0.50, green: 0.55, blue: 0.66)
        }
    }
}
