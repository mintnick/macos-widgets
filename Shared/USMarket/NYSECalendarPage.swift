import Foundation

/// Reads NYSE's "Holidays & Trading Hours" page.
enum NYSECalendarPage {
    static let url = URL(string: "https://www.nyse.com/trade/hours-calendars")!

    private static let months = [
        "January", "February", "March", "April", "May", "June",
        "July", "August", "September", "October", "November", "December",
    ]

    /// Nil unless the whole page makes sense, so a redesign can't produce a half-right calendar.
    static func parse(_ html: String) -> MarketCalendar? {
        let html = html.replacing(/<(script|style|sup)\b[\s\S]*?<\/\1>/, with: " ")
        guard let table = html.firstMatch(of: /<table[\s\S]*?<\/table>/)?.output else { return nil }

        let rows = table.matches(of: /<tr[\s\S]*?<\/tr>/).map { row in
            row.output.matches(of: /<t[hd]\b[\s\S]*?<\/t[hd]>/).map { text(in: $0.output) }
        }
        guard let years = rows.first?.dropFirst().map({ Int($0) }), !years.isEmpty else { return nil }

        var calendar = MarketCalendar()
        for (column, year) in years.enumerated() {
            guard let year else { return nil }
            let holidays = rows.dropFirst().compactMap { row -> MarketDay? in
                guard row.indices.contains(column + 1),
                      let match = row[column + 1].firstMatch(of: /([A-Z][a-z]+) (\d{1,2})\b/),
                      let day = day(match.output.1, match.output.2, year)
                else { return nil }
                return day
            }
            guard (8...14).contains(holidays.count), !holidays.contains(where: \.isWeekend) else { return nil }
            calendar.published[year] = .init(holidays: Set(holidays), earlyCloses: [])
        }

        // "Each market will close early at 1:00 p.m. (…) on Friday, November 27, 2026, November 26, 2027…"
        // Stops at the next sentence, about "NYSE American…", so that it can't swallow the next note.
        for note in text(in: html[...]).matches(of: /close early at 1:00 p\.m\.(.*?)NYSE/) {
            for match in note.output.1.matches(of: /([A-Z][a-z]+) (\d{1,2}), (\d{4})/) {
                guard let year = Int(match.output.3), let day = day(match.output.1, match.output.2, year) else { continue }
                calendar.published[year]?.earlyCloses.insert(day)
            }
        }
        // The day after Thanksgiving always closes early.
        return calendar.published.values.allSatisfy { !$0.earlyCloses.isEmpty } ? calendar : nil
    }

    private static func day(_ month: Substring, _ day: Substring, _ year: Int) -> MarketDay? {
        guard let month = months.firstIndex(of: String(month)), let day = Int(day) else { return nil }
        return MarketDay(year, month + 1, day)
    }

    private static func text(in html: Substring) -> String {
        html.replacing(/<[^>]*>/, with: " ")
            .replacing("&nbsp;", with: " ")
            .replacing(/\s+/, with: " ")
            .trimmingCharacters(in: .whitespaces)
    }
}
