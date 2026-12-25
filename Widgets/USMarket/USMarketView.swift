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
                countdown(minutes: period.minutesLeft(at: date))
                    .foregroundStyle(neon.mix(with: .white, by: 0.8))
                    .glow(neon)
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

    /// "6时30分", with units so it can't be read as a time of day.
    private func countdown(minutes: Int) -> Text {
        func number(_ value: Int) -> Text {
            Text("\(value)").font(.system(size: 19, weight: .medium, design: .rounded)).monospacedDigit()
        }
        func unit(_ name: String) -> Text {
            Text(name).font(.system(size: 12, weight: .medium, design: .rounded))
        }
        let rest = Text("\(number(minutes % 60))\(unit(" 分"))")
        return minutes < 60 ? rest : Text("\(number(minutes / 60))\(unit(" 时 "))\(rest)")
    }
}

private struct MarketDial: View {
    let segments: [MarketSchedule.Segment]
    let current: MarketSession
    let minute: Int

    private static let ringWidth = 14.0
    private static let cornerRadius = 3.5

    var body: some View {
        GeometryReader { proxy in
            let radius = min(proxy.size.width, proxy.size.height) / 2
            let center = CGPoint(x: proxy.size.width / 2, y: proxy.size.height / 2)
            let ring = radius - Self.ringWidth / 2

            ZStack {
                // All the light first, then the tubes, so no halo falls across a neighbour.
                ForEach(segments, id: \.minutes.lowerBound) { segment in
                    NeonHalo(
                        shape: tube(segment.minutes, center: center, radius: ring), color: segment.session.neon,
                        isLit: isLit(segment))
                }
                ForEach(segments, id: \.minutes.lowerBound) { segment in
                    NeonTube(
                        shape: tube(segment.minutes, center: center, radius: ring), color: segment.session.neon,
                        isLit: isLit(segment))
                }
                ForEach(labelledMinutes, id: \.self) { minute in
                    Text(minute % 60 == 0 ? "\(minute / 60)" : "\(minute / 60):\(minute % 60)")
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .foregroundStyle(.white.opacity(0.92))
                        // "9:30" is wider, so it sits further in.
                        .position(point(
                            from: center, radius: radius - Self.ringWidth - (minute % 60 == 0 ? 10 : 15),
                            at: angle(minute)))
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

    /// When each session starts, or plain hours on a day with too few to tell the time by.
    private var labelledMinutes: [Int] {
        let starts = segments.map(\.minutes.lowerBound).filter { $0 > 0 }
        // The evening break is too short for two labels; the overnight start after it matters more.
        let spaced = starts.filter { start in !starts.contains { $0 > start && $0 - start < 90 } }
        return spaced.count > 1 ? spaced : [0, 6, 12, 18].map { $0 * 60 }
    }

    /// A ring segment with rounded corners: a smaller one, grown by an outline with round joins.
    private func tube(_ minutes: Range<Int>, center: CGPoint, radius: Double) -> Path {
        let inset = Angle.degrees(1.6) + .radians(Self.cornerRadius / radius)
        let core = Path { path in
            path.addArc(
                center: center, radius: radius,
                startAngle: angle(minutes.lowerBound) + inset, endAngle: angle(minutes.upperBound) - inset,
                clockwise: false)
        }
        .strokedPath(StrokeStyle(lineWidth: Self.ringWidth - Self.cornerRadius * 2))
        return core.union(core.strokedPath(StrokeStyle(lineWidth: Self.cornerRadius * 2, lineJoin: .round)))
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
    let shape: Path
    let color: Color
    let isLit: Bool

    var body: some View {
        ZStack {
            if isLit {
                shape.fill(color).blur(radius: 16).opacity(0.5)
                shape.fill(color).blur(radius: 8).opacity(0.45)
                shape.fill(color).blur(radius: 3.5).opacity(0.55)
            } else {
                shape.fill(color).blur(radius: 6).opacity(0.35)
            }
        }
        .blendMode(.plusLighter)
    }
}

/// The tube itself, one even band, slightly paler towards the middle. The highlight is the shape
/// blurred inside its own outline, so it has no edge.
private struct NeonTube: View {
    let shape: Path
    let color: Color
    let isLit: Bool

    var body: some View {
        ZStack {
            shape.fill(color.mix(with: .black, by: isLit ? 0.08 : 0.26))
            shape.fill(.white)
                .blur(radius: 6)
                .opacity(isLit ? 0.22 : 0.06)
                .mask { shape }
        }
    }
}

private extension View {
    func glow(_ color: Color) -> some View {
        shadow(color: color.opacity(0.5), radius: 2.5).shadow(color: color.opacity(0.3), radius: 8)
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
