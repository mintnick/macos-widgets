import SwiftUI

/// Four rows: city on the left, time on the right.
struct WorldClockView: View {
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
        let name = Text(labelStyle == .name ? city.name : city.code(at: date))
            .font(.system(size: 13, weight: .medium))
        let offset = Text(city.utcOffset(at: date))
            .font(.system(size: 9, weight: .medium, design: .monospaced))
            .foregroundStyle(.secondary)
        return HStack(spacing: 3) {
            // A long name leaves no room beside it, so the offset moves to the line below.
            ViewThatFits(in: .horizontal) {
                VStack(alignment: .leading, spacing: 0) {
                    HStack(alignment: .firstTextBaseline, spacing: 3) {
                        name
                        offset
                    }
                    if !day.isEmpty {
                        smallText(day)
                    }
                }
                VStack(alignment: .leading, spacing: 0) {
                    name.minimumScaleFactor(0.7)
                    HStack(alignment: .firstTextBaseline, spacing: 3) {
                        if !day.isEmpty {
                            smallText(day)
                        }
                        offset
                    }
                }
            }
            Spacer(minLength: 0)
            HStack(alignment: .firstTextBaseline, spacing: 2) {
                Text(reading.time)
                    .font(.system(size: 25, weight: .semibold, design: .rounded))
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

    private func smallText(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 9))
            .foregroundStyle(.secondary)
    }
}
