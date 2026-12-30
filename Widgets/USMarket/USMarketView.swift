import SwiftUI

/// How long until the market next opens or closes, above a bar of the current trading day.
/// Always dark, whatever the system appearance.
struct USMarketView: View {
    static let background = LinearGradient(
        colors: [Color(red: 0.07, green: 0.07, blue: 0.12), Color(red: 0.02, green: 0.02, blue: 0.05)],
        startPoint: .top, endPoint: .bottom)

    let date: Date
    let schedule: MarketSchedule

    var body: some View {
        let period = schedule.period(at: date)
        let minutesLeft = period.minutesLeft(at: date)

        VStack(alignment: .leading, spacing: 0) {
            countdown(minutes: minutesLeft)
                .foregroundStyle(.white)
                .minimumScaleFactor(0.7)
                // Only the digits that change move; by default the whole line fades out and in.
                .contentTransition(.numericText(countsDown: true))
                .animation(.smooth(duration: 0.5), value: minutesLeft)
                // Keeps the line below in place when a long countdown shrinks.
                .frame(height: 36)
            milestone(ending: period)
                .font(.system(size: 21, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
                .minimumScaleFactor(0.7)
                .padding(.top, 5)
            Spacer(minLength: 0)

            if let day = schedule.tradingDay(at: date) {
                TradingDayBar(sessions: schedule.sessions(of: day), date: date)
            } else if let day = schedule.nextTradingDay(after: date) {
                TradingDayBar(sessions: schedule.sessions(of: day), date: nil)
            }
        }
        .lineLimit(1)
        .padding(.horizontal, 14)
        .padding(.top, 19)
        .padding(.bottom, 15)
        .environment(\.colorScheme, .dark)
    }

    /// "1天5小时43分后", without the parts that are zero.
    private func countdown(minutes: Int) -> Text {
        let parts = [
            (minutes / 1440, "天"), (minutes % 1440 / 60, "小时"), (minutes % 60, minutes < 60 ? "分钟" : "分"),
        ].filter { $0.0 > 0 }
        let duration = parts.reduce(Text(verbatim: "")) { text, part in
            let number = Text(verbatim: "\(part.0)")
                .font(.system(size: 29, weight: .semibold, design: .rounded)).monospacedDigit()
            return Text("\(text)\(number)\(unit(part.1))")
        }
        return Text("\(duration)\(unit("后"))")
    }

    private func unit(_ name: String) -> Text {
        Text(verbatim: name).font(.system(size: 14, weight: .medium, design: .rounded))
    }

    /// "开始31日盘中" or "31日夜盘收盘". The date is the trading day's, so an overnight session has
    /// the date of the morning it ends.
    private func milestone(ending period: MarketSchedule.Period) -> Text {
        func name(_ session: MarketSession, at moment: Date) -> Text {
            let day = schedule.tradingDay(at: moment).map { "\($0.day)日" } ?? ""
            return Text("\(Text(verbatim: day))\(Text(verbatim: session.name).foregroundStyle(session.textColor))")
        }
        return switch schedule.milestone(ending: period) {
        case .opens(let session): Text("开始\(name(session, at: period.end))")
        case .closes(let session): Text("\(name(session, at: period.start))收盘")
        }
    }
}

/// The sessions of one trading day, each as wide as it is long. Grey when `date` is nil.
private struct TradingDayBar: View {
    let sessions: [MarketSchedule.Period]
    let date: Date?

    private static let height = 12.0
    private static let gap = 2.0

    var body: some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            ZStack(alignment: .topLeading) {
                ForEach(sessions, id: \.start) { session in
                    let start = fraction(session.start) * width
                    let length = fraction(session.end) * width - start
                    let isCurrent = date.map { session.start <= $0 && $0 < session.end } ?? false
                    VStack(spacing: 6) {
                        RoundedRectangle(cornerRadius: 3.5)
                            .fill(date == nil ? Color.white.opacity(0.18) : session.session.neon.opacity(isCurrent ? 1 : 0.4))
                            .frame(width: max(0, length - Self.gap), height: Self.height)
                            .shadow(color: session.session.neon.opacity(isCurrent ? 0.6 : 0), radius: 4)
                        Text(session.session.name)
                            .font(.system(size: 11, weight: isCurrent ? .bold : .medium, design: .rounded))
                            .foregroundStyle(isCurrent ? session.session.textColor : .white.opacity(date == nil ? 0.3 : 0.5))
                            .fixedSize()
                    }
                    .frame(width: length)
                    .offset(x: start)
                }
                if let date {
                    Capsule()
                        .fill(.white)
                        .frame(width: 3, height: Self.height + 6)
                        .shadow(color: .black.opacity(0.8), radius: 1.5)
                        .offset(x: fraction(date) * (width - 3), y: -3)
                }
            }
        }
        .frame(height: 32)
    }

    /// How far through the trading day a moment is. Stays at the end once trading is over.
    private func fraction(_ moment: Date) -> Double {
        guard let start = sessions.first?.start, let end = sessions.last?.end else { return 0 }
        return min(1, max(0, moment.timeIntervalSince(start) / end.timeIntervalSince(start)))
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

    /// Paler, so the darker colours stay readable as text.
    var textColor: Color { neon.mix(with: .white, by: 0.3) }
}
