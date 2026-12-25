import Foundation
import Testing

struct UsageTests {
    @Test func parsesBothWindows() {
        let text = """
        You are currently using your subscription to power your Claude Code usage

        Current session: 3% used · 18m of 5h · resets Dec 25 at 6:50pm (Pacific/Auckland)
        Current week (all models): 42% used · day 1 of 7 · resets Dec 31 at 7pm (Pacific/Auckland)

        Last 24h · 16 requests · 2 sessions
          66%  Turn off MCP servers you don't use · 27k tokens per request
        """
        #expect(UsageSnapshot(usageText: text) == UsageSnapshot(
            fiveHour: .init(percentUsed: 3, resets: "Dec 25 at 6:50pm"),
            weekly: .init(percentUsed: 42, resets: "Dec 31 at 7pm")
        ))
    }

    @Test func resetTimeIsOptional() {
        let text = "Current session: 0% used\nCurrent week (all models): 100% used"
        #expect(UsageSnapshot(usageText: text) == UsageSnapshot(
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
        #expect(UsageSnapshot(usageText: text)?.weekly.percentUsed == 12)
    }

    @Test func rejectsMissingWindow() {
        #expect(UsageSnapshot(usageText: "Current session: 5% used") == nil)
        #expect(UsageSnapshot(usageText: "Something else entirely") == nil)
    }

    @Test func menuBarTitleFollowsDisplaySetting() {
        let snapshot = UsageSnapshot(
            fiveHour: .init(percentUsed: 3, resets: nil), weekly: .init(percentUsed: 42, resets: nil))
        #expect(UsageDisplay.both.title(for: snapshot) == "3% · 42%")
        #expect(UsageDisplay.fiveHour.title(for: snapshot) == "3%")
        #expect(UsageDisplay.weekly.title(for: snapshot) == "42%")
        #expect(UsageDisplay.both.title(for: nil) == "–% · –%")
    }

    @Test func reportsCommandErrors() {
        #expect(throws: UsageError.commandFailed("Not logged in")) {
            try UsageClient.decode(Data(#"{"is_error":true,"result":"Not logged in"}"#.utf8))
        }
        #expect(throws: UsageError.unexpectedOutput) {
            try UsageClient.decode(Data("not json".utf8))
        }
    }
}
