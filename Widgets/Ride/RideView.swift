import SwiftUI

/// Today above tomorrow: whether to ride, then the rain and wind behind it.
struct RideView: View {
    enum Content: Sendable {
        case advice(place: String, today: RideAdvice, tomorrow: RideAdvice, isStale: Bool)
        case message(String)
    }

    @Environment(\.colorScheme) private var colorScheme

    let content: Content

    var body: some View {
        switch content {
        case .message(let message):
            Text(message)
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(14)
        case .advice(let place, let today, let tomorrow, let isStale):
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 4) {
                    Text(place)
                    Spacer(minLength: 0)
                    if isStale {
                        Label("数据较旧", systemImage: "exclamationmark.circle.fill").foregroundStyle(red)
                    }
                }
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(.secondary)
                Spacer(minLength: 4)
                row("今天", today)
                Spacer(minLength: 4)
                row("明天", tomorrow)
            }
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(14)
        }
    }

    private func row(_ day: String, _ advice: RideAdvice) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(day).font(.system(size: 13, weight: .medium))
                Text(verdict(advice).text)
                    .font(.system(size: 19, weight: .bold))
                    .foregroundStyle(verdict(advice).color)
            }
            switch advice {
            case .over:
                detail("\(RideLimits.ridingHours.upperBound) 点后不再判断", isProblem: false)
            case .unknown:
                detail("预报不完整", isProblem: false)
            case .known(let ride):
                detail(ride.rainText, isProblem: ride.isWet)
                detail(ride.windText, isProblem: ride.isWindy)
            }
        }
        .accessibilityElement(children: .combine)
    }

    private func verdict(_ advice: RideAdvice) -> (text: String, color: Color) {
        switch advice {
        case .over: ("已结束", .secondary)
        case .unknown: ("暂无数据", .secondary)
        case .known(let ride): ride.isSuitable ? ("适合骑车", green) : ("不宜骑车", red)
        }
    }

    private func detail(_ text: String, isProblem: Bool) -> some View {
        Text(text)
            .font(.system(size: 11, weight: isProblem ? .semibold : .regular))
            .foregroundStyle(isProblem ? red : .secondary)
    }

    /// Darker on a light background, to stay readable.
    private var green: Color { colorScheme == .dark ? .green : .green.mix(with: .black, by: 0.2) }
    private var red: Color { colorScheme == .dark ? .red : .red.mix(with: .black, by: 0.2) }
}
