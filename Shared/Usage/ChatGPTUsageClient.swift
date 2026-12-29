import Foundation

/// Reads the Codex limits of a ChatGPT plan by asking the `codex` program that comes with the ChatGPT
/// app. It does its own authentication, so this app never touches the account's credentials, and
/// reading the limits uses no tokens.
struct ChatGPTUsageClient: Sendable {
    private struct Message: Decodable {
        struct Result: Decodable { var rateLimits: Limits? }
        struct Limits: Decodable { var primary, secondary: Limit? }
        struct Limit: Decodable {
            var usedPercent: Double
            var windowDurationMins: Int?
            var resetsAt: Double?
        }
        struct Failure: Decodable { var message: String }

        var id: Int?
        var result: Result?
        var error: Failure?
    }

    private static let requests = """
        {"id":0,"method":"initialize","params":{"clientInfo":{"name":"macwidgets","title":"MacWidgets","version":"1.0"}}}
        {"method":"initialized"}
        {"id":1,"method":"account/rateLimits/read"}

        """

    var timeout: TimeInterval = 30

    func fetch() async throws -> UsageSnapshot {
        let timeout = timeout
        return try await withCheckedThrowingContinuation { continuation in
            DispatchQueue.global(qos: .utility).async {
                continuation.resume(with: Result { try Self.run(timeout: timeout) })
            }
        }
    }

    /// Reads one line of output. Nil if it isn't the answer to the limits request.
    static func decode(_ line: Data) throws -> UsageSnapshot? {
        guard let message = try? JSONDecoder().decode(Message.self, from: line) else {
            // Unrelated messages can have any shape, but the answer must be readable.
            struct Header: Decodable { var id: Int? }
            if (try? JSONDecoder().decode(Header.self, from: line))?.id == 1 { throw UsageError.unexpectedOutput }
            return nil
        }
        if let error = message.error { throw UsageError.commandFailed(String(error.message.prefix(200))) }
        guard message.id == 1 else { return nil }

        // Told apart by length: on some plans the only limit is a weekly one.
        let limits = [message.result?.rateLimits?.primary, message.result?.rateLimits?.secondary].compactMap(\.self)
        func window(where matches: (Int) -> Bool) -> UsageSnapshot.Window? {
            limits.first { $0.windowDurationMins.map(matches) ?? false }.map {
                .init(
                    percentUsed: Int($0.usedPercent.rounded()),
                    resets: $0.resetsAt.map { Date(timeIntervalSince1970: $0) })
            }
        }
        let day = 24 * 60
        let snapshot = UsageSnapshot(fiveHour: window { $0 < day }, weekly: window { $0 >= day })
        if snapshot.fiveHour == nil, snapshot.weekly == nil { throw UsageError.unexpectedOutput }
        return snapshot
    }

    private static func locateCodex() -> URL? {
        let home = FileManager.default.homeDirectoryForCurrentUser.path
        return [
            "/Applications/ChatGPT.app/Contents/Resources/codex-cli/bin/codex",
            "\(home)/.local/bin/codex",
            "/opt/homebrew/bin/codex",
            "/usr/local/bin/codex",
        ]
        .first(where: FileManager.default.isExecutableFile(atPath:))
        .map { URL(filePath: $0) }
    }

    private static func run(timeout: TimeInterval) throws -> UsageSnapshot {
        guard let codex = locateCodex() else { throw UsageError.notInstalled("ChatGPT") }

        let process = Process()
        let input = Pipe()
        let output = Pipe()
        process.executableURL = codex
        process.arguments = ["app-server"]
        process.currentDirectoryURL = URL(filePath: "/")
        process.standardInput = input
        process.standardOutput = output
        process.standardError = FileHandle.nullDevice
        // If codex quits early, writing should fail instead of ending this app.
        _ = fcntl(input.fileHandleForWriting.fileDescriptor, F_SETNOSIGPIPE, 1)
        try process.run()

        let pid = process.processIdentifier
        let watchdog = DispatchWorkItem { kill(pid, SIGKILL) }
        DispatchQueue.global(qos: .utility).asyncAfter(deadline: .now() + timeout, execute: watchdog)
        // It keeps running until its input is closed or it is told to stop.
        defer {
            if process.isRunning { process.terminate() }
            process.waitUntilExit()
            watchdog.cancel()
        }

        try input.fileHandleForWriting.write(contentsOf: Data(requests.utf8))
        var buffer = Data()
        while case let chunk = output.fileHandleForReading.availableData, !chunk.isEmpty {
            buffer.append(chunk)
            while let end = buffer.firstIndex(of: UInt8(ascii: "\n")) {
                let line = Data(buffer[..<end])
                buffer = Data(buffer[buffer.index(after: end)...])
                if let snapshot = try decode(line) { return snapshot }
            }
        }
        process.waitUntilExit()
        if process.terminationReason == .uncaughtSignal { throw UsageError.timedOut }
        throw UsageError.commandFailed("退出码 \(process.terminationStatus)")
    }
}
