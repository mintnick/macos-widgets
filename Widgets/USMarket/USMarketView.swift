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

    private static let ringWidth = 17.0

    var body: some View {
        GeometryReader { proxy in
            let radius = min(proxy.size.width, proxy.size.height) / 2
            let center = CGPoint(x: proxy.size.width / 2, y: proxy.size.height / 2)
            let ring = radius - Self.ringWidth / 2

            ZStack {
                // All the light first, then the tubes, so no halo falls across a neighbour.
                ForEach(segments, id: \.minutes.lowerBound) { segment in
                    NeonHalo(
                        path: arc(segment.minutes, center: center, radius: ring), color: segment.session.neon,
                        isLit: isLit(segment), width: Self.ringWidth)
                }
                ForEach(segments, id: \.minutes.lowerBound) { segment in
                    NeonTube(
                        path: arc(segment.minutes, center: center, radius: ring), color: segment.session.neon,
                        isLit: isLit(segment), width: Self.ringWidth)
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

    /// By session, not time: overnight is in two parts, either side of midnight.
    private func isLit(_ segment: MarketSchedule.Segment) -> Bool {
        segment.session == current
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

/// Light scattering from a tube into the dark: strong close by, wide and faint further out.
private struct NeonHalo: View {
    let path: Path
    let color: Color
    let isLit: Bool
    let width: Double

    var body: some View {
        ZStack {
            if isLit {
                path.stroke(color, lineWidth: width * 1.5).blur(radius: 18).opacity(0.45)
                path.stroke(color, lineWidth: width * 1.2).blur(radius: 9).opacity(0.5)
                path.stroke(color, lineWidth: width).blur(radius: 3.5).opacity(0.7)
            } else {
                path.stroke(color, lineWidth: width).blur(radius: 6).opacity(0.45)
            }
        }
        .blendMode(.plusLighter)
    }
}

/// The tube itself, one even band. Overexposed, above all when lit: paler towards the middle, with the
/// white blurred wide enough to leave no edge inside.
private struct NeonTube: View {
    let path: Path
    let color: Color
    let isLit: Bool
    let width: Double

    var body: some View {
        ZStack {
            path.stroke(isLit ? color : color.mix(with: .black, by: 0.22), lineWidth: width)
            path.stroke(.white, lineWidth: width * 0.6)
                .blur(radius: 5)
                .opacity(isLit ? 0.4 : 0.1)
                .mask { path.stroke(lineWidth: width) }
        }
    }
}

private extension View {
    func glow(_ color: Color) -> some View {
        shadow(color: color.opacity(0.65), radius: 2.5).shadow(color: color.opacity(0.35), radius: 8)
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
        case .overnight: Color(red: 0.48, green: 0.30, blue: 1.00)
        case .preMarket: Color(red: 1.00, green: 0.16, blue: 0.62)
        case .regular: Color(red: 0.00, green: 1.00, blue: 0.62)
        case .afterHours: Color(red: 0.00, green: 0.80, blue: 1.00)
        case .closed: Color(red: 0.42, green: 0.52, blue: 0.72)
        }
    }
}
