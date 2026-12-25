import Foundation
import Testing

struct UsageTests {
    private static let now = try! Date("2026-12-25T03:20:00Z", strategy: .iso8601) // 16:20 in Auckland

    private func snapshot(_ text: String, now: Date = Self.now) -> UsageSnapshot? {
        UsageSnapshot(usageText: text, now: now)
    }

    @Test func parsesBothWindows() throws {
        let text = """
        You are currently using your subscription to power your Claude Code usage

        Current session: 3% used · 18m of 5h · resets Dec 25 at 6:50pm (Pacific/Auckland)
        Current week (all models): 42% used · day 1 of 7 · resets Dec 31 at 7pm (Pacific/Auckland)

        Last 24h · 16 requests · 2 sessions
          66%  Turn off MCP servers you don't use · 27k tokens per request
        """
        #expect(try snapshot(text) == UsageSnapshot(
            fiveHour: .init(percentUsed: 3, resets: Date("2026-12-25T05:50:00Z", strategy: .iso8601)),
            weekly: .init(percentUsed: 42, resets: Date("2026-12-31T06:00:00Z", strategy: .iso8601))
        ))
    }

    @Test func resetCanBeNextYearOrWithoutADay() throws {
        let text = """
        Current session: 1% used · resets 12:30am (Pacific/Auckland)
        Current week (all models): 2% used · resets Jan 1 at 7pm (Pacific/Auckland)
        """
        let result = snapshot(text)
        #expect(try result?.fiveHour.resets == Date("2026-12-25T11:30:00Z", strategy: .iso8601))
        #expect(try result?.weekly.resets == Date("2027-01-01T06:00:00Z", strategy: .iso8601))
    }

    @Test func resetTimeIsOptional() {
        #expect(snapshot("Current session: 0% used\nCurrent week (all models): 100% used") == UsageSnapshot(
            fiveHour: .init(percentUsed: 0, resets: nil),
            weekly: .init(percentUsed: 100, resets: nil)
        ))
    }

    @Test func ignoresPerModelWeeklyLimit() {
        let text = """
        Current session: 5% used
        Current week (Opus only): 80% used
        Current week (all models): 12% used
        """
        #expect(snapshot(text)?.weekly.percentUsed == 12)
    }

    @Test func rejectsMissingWindow() {
        #expect(snapshot("Current session: 5% used") == nil)
        #expect(snapshot("Something else entirely") == nil)
    }

    @Test func reportsCommandErrors() {
        #expect(throws: UsageError.commandFailed("Not logged in")) {
            try UsageClient.decode(Data(#"{"is_error":true,"result":"Not logged in"}"#.utf8))
        }
        #expect(throws: UsageError.unexpectedOutput) {
            try UsageClient.decode(Data("not json".utf8))
        }
    }

    @Test(arguments: [(30, "刚刚"), (13 * 60, "13 分钟"), (119 * 60, "1 小时"), (50 * 3600, "2 天")])
    func wordsAge(seconds: Int, text: String) {
        #expect(UsageText.age(of: Self.now, at: Self.now.addingTimeInterval(Double(seconds))) == text)
    }

    @Test(arguments: [
        (0, "已重置"), (90, "2 分钟后"), (2 * 3600 + 600, "2 小时后"), (6 * 24 * 3600, "星期四"),
    ])
    func wordsReset(seconds: Int, text: String) {
        let date = Self.now.addingTimeInterval(Double(seconds))
        #expect(UsageText.reset(date, at: Self.now, timeZone: TimeZone(identifier: "Pacific/Auckland")!) == text)
    }

    @Test func percentageEndsAtReset() {
        let window = UsageSnapshot.Window(percentUsed: 80, resets: Self.now)
        #expect(window.percentUsed(at: Self.now.addingTimeInterval(-1)) == 80)
        #expect(window.percentUsed(at: Self.now) == 0)
    }

    @Test func reportSurvivesSaving() throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: folder) }
        let file = folder.appending(path: "usage.json")
        let report = UsageReport(
            snapshot: .init(fiveHour: .init(percentUsed: 1, resets: Self.now), weekly: .init(percentUsed: 2)),
            updated: Self.now, attempted: Self.now, errorMessage: "x")
        try report.save(to: file)
        #expect(UsageReport.load(from: file) == report)
    }
}
