import SwiftUI

/// Three rows: city and its offset from UTC on the left, time on the right.
struct WorldClockView: View {
    @Environment(\.colorScheme) private var colorScheme

    let date: Date
    let cities: [City]
    var hourStyle = HourStyle.twentyFour
    var labelStyle = LabelStyle.name

    var body: some View {
        VStack(spacing: 0) {
            // By position: the same city can be chosen twice.
            ForEach(cities.indices, id: \.self) { index in
                row(for: cities[index])
                    .frame(maxHeight: .infinity)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
    }

    private func row(for city: City) -> some View {
        let reading = ClockReading(at: date, in: city.timeZone, style: hourStyle)
        let day = reading.dayOffset == 0 ? "" : reading.dayOffset > 0 ? "明天" : "昨天"
        return HStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 1) {
                Text(labelStyle == .name ? city.name : city.code(at: date))
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(nameColor(secondsAhead: city.secondsAhead(at: date)))
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text(city.utcOffset(at: date))
                        .font(.system(size: 11, weight: .medium, design: .monospaced))
                    if !day.isEmpty {
                        Text(day).font(.system(size: 10))
                    }
                }
                .foregroundStyle(.secondary)
            }
            // Long names shrink rather than lose their last characters.
            .minimumScaleFactor(0.5)
            Spacer(minLength: 4)
            HStack(alignment: .firstTextBaseline, spacing: 2) {
                Text(reading.time)
                    // Smaller on a 12-hour clock, to make room for AM or PM.
                    .font(.system(size: hourStyle == .twelve ? 26 : 29, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    // Only the digits that change move; by default the whole time fades out and in.
                    .contentTransition(.numericText())
                    .animation(.smooth(duration: 0.5), value: reading.time)
                if let halfOfDay = reading.halfOfDay {
                    // Monospaced, so the digits line up whether it is AM or PM.
                    Text(halfOfDay)
                        .font(.system(size: 9, weight: .semibold, design: .monospaced))
                        .foregroundStyle(.secondary)
                }
            }
            .fixedSize()
        }
        .lineLimit(1)
        .accessibilityElement(children: .combine)
    }

    /// Green ahead of the Mac's own time, red behind it. Darker on a light background, to stay readable.
    private func nameColor(secondsAhead: Int) -> Color {
        if secondsAhead == 0 { return .primary }
        let color: Color = secondsAhead > 0 ? .green : .red
        return colorScheme == .dark ? color : color.mix(with: .black, by: 0.2)
    }
}
