import AppKit
import Observation
import Translation

@MainActor
@Observable
final class TranslateStore {
    struct LanguagePair: Equatable {
        var source: TranslationLanguage
        var target: TranslationLanguage
    }

    enum Problem: Equatable {
        case failed(String)
        case needsLanguagePack
    }

    // MARK: Panel

    var input = "" {
        didSet { if input != oldValue { translateSoon() } }
    }
    /// Nil means automatic.
    var chosenSource: TranslationLanguage? {
        didSet { if chosenSource != oldValue { translateSoon() } }
    }
    var chosenTarget: TranslationLanguage? {
        didSet { if chosenTarget != oldValue { translateSoon() } }
    }

    private(set) var output = ""
    private(set) var dictionary = DictionaryResult()
    private(set) var problem: Problem?
    private(set) var isTranslating = false
    /// The languages of the current text, with the automatic choices filled in.
    private(set) var languages: LanguagePair?
    /// The language pack to offer in the settings.
    private(set) var languagePack = LanguagePair(source: .chinese, target: .english)

    // MARK: Settings

    /// Also set to false by the system when the user drags the item out of the menu bar.
    var isShown: Bool {
        didSet { defaults.set(isShown, forKey: Key.isShown) }
    }

    private enum Key {
        static let isShown = "translate.isShown"
    }

    private let defaults = UserDefaults.standard
    private var task: Task<Void, Never>?

    init() {
        isShown = defaults.object(forKey: Key.isShown) as? Bool ?? true
    }

    func copyOutput() {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(output, forType: .string)
    }

    // MARK: Translating

    /// Waits for a pause in typing.
    func translateSoon() {
        task?.cancel()
        problem = nil
        let text = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty, let source = chosenSource ?? TranslationLanguage.detect(text) else {
            output = text
            dictionary = DictionaryResult()
            languages = nil
            isTranslating = false
            return
        }
        let pair = LanguagePair(source: source, target: chosenTarget ?? source.defaultTarget)
        languages = pair
        isTranslating = true

        task = Task {
            do {
                try await Task.sleep(for: .milliseconds(300))
                // Unfinished pinyin isn't text yet.
                while Self.isComposing { try await Task.sleep(for: .milliseconds(200)) }
                let found = await SystemDictionary.shared.lookUp(text, from: pair.source, to: pair.target)
                try Task.checkCancellation()
                dictionary = found
                let result = try await translate(text, pair)
                try Task.checkCancellation()
                output = result
            } catch {
                // A newer translation has taken over.
                if Task.isCancelled { return }
                output = ""
                problem = error as? Problem ?? .failed(error.localizedDescription)
            }
            isTranslating = false
        }
    }

    private static var isComposing: Bool {
        (NSApplication.shared.keyWindow?.firstResponder as? NSTextView)?.hasMarkedText() ?? false
    }

    private func translate(_ text: String, _ pair: LanguagePair) async throws -> String {
        if pair.source == pair.target { return text }
        do {
            return try await Self.translateLocally(text, pair)
        } catch TranslationError.notInstalled {
            languagePack = pair
            throw Problem.needsLanguagePack
        } catch TranslationError.unsupportedLanguagePairing {
            throw Problem.failed("不支持从\(pair.source.name)翻译成\(pair.target.name)")
        }
    }

    private nonisolated static func translateLocally(
        _ text: String, _ pair: LanguagePair
    ) async throws -> String {
        let session = TranslationSession(
            installedSource: pair.source.locale, target: pair.target.locale)
        return try await session.translate(text).targetText
    }
}

extension TranslateStore.Problem: Error {}
