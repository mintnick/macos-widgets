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
        let detail = day + (reading.halfOfDay ?? "")
        return HStack(spacing: 6) {
            VStack(alignment: .leading, spacing: 0) {
                Text(labelStyle == .name ? city.name : city.code(at: date))
                    .font(.system(size: 13, weight: .medium))
                    .minimumScaleFactor(0.7)
                if !detail.isEmpty {
                    Text(detail)
                        .font(.system(size: 9))
                        .foregroundStyle(.secondary)
                }
            }
            Spacer(minLength: 0)
            Text(reading.time)
                .font(.system(size: 25, weight: .semibold, design: .rounded))
                .monospacedDigit()
                // Only the digits that change move; by default the whole time fades out and in.
                .contentTransition(.numericText())
                .animation(.smooth(duration: 0.5), value: reading.time)
                .fixedSize()
        }
        .lineLimit(1)
        .accessibilityElement(children: .combine)
    }
}
