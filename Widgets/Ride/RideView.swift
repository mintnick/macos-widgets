import SwiftUI

/// Today above tomorrow: whether to ride, then the rain and wind behind it. The top line has the city
/// and anything that went wrong.
struct RideView: View {
    @Environment(\.colorScheme) private var colorScheme

    let city: String?
    let problem: String?
    let today: RideAdvice
    let tomorrow: RideAdvice

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 4) {
                if let city { Text(city) }
                Spacer(minLength: 0)
                if let problem {
                    HStack(spacing: 3) {
                        Image(systemName: "exclamationmark.circle.fill")
                        Text(problem)
                    }
                    .foregroundStyle(red)
                    .layoutPriority(1)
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
                detail("没有完整的预报", isProblem: false)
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
