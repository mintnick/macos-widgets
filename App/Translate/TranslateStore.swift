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
        case needsKey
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
    var provider: TranslationProvider {
        didSet {
            guard provider != oldValue else { return }
            defaults.set(provider.rawValue, forKey: Key.provider)
            translateSoon()
        }
    }
    private var chosenModels: [String: String] {
        didSet { defaults.set(chosenModels, forKey: Key.models) }
    }

    private enum Key {
        static let isShown = "translate.isShown"
        static let provider = "translate.provider"
        static let models = "translate.models"
    }

    private let defaults = UserDefaults.standard
    /// Read from the keychain once, because macOS may ask for permission each time.
    private var keys: [TranslationProvider: String] = [:]
    private var task: Task<Void, Never>?

    init() {
        isShown = defaults.object(forKey: Key.isShown) as? Bool ?? true
        provider = defaults.string(forKey: Key.provider).flatMap(TranslationProvider.init) ?? .local
        chosenModels = defaults.dictionary(forKey: Key.models) as? [String: String] ?? [:]
    }

    func model(for provider: TranslationProvider) -> String {
        let models = provider.models.map(\.id)
        return chosenModels[provider.rawValue].flatMap { models.contains($0) ? $0 : nil }
            ?? models.first ?? ""
    }

    func setModel(_ model: String, for provider: TranslationProvider) {
        chosenModels[provider.rawValue] = model
        translateSoon()
    }

    func saveKey(_ key: String, for provider: TranslationProvider) throws {
        try APIKeychain.save(key, for: provider)
        keys[provider] = key
        translateSoon()
    }

    func deleteKey(for provider: TranslationProvider) throws {
        try APIKeychain.delete(for: provider)
        keys[provider] = nil
        translateSoon()
    }

    /// Translates one word, to check the key, the account's credit and the model.
    func test(_ provider: TranslationProvider) async throws {
        guard let translator = try onlineTranslator(for: provider) else {
            throw TranslationFailure(message: "还没有保存 API key")
        }
        _ = try await translator.translate("你好", from: .chinese, to: .english)
    }

    func copyOutput() {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(output, forType: .string)
    }

    // MARK: Translating

    /// Waits for a pause in typing. Online services bill each request, so they wait longer.
    func translateSoon() {
        task?.cancel()
        problem = nil
        let text = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty, let source = chosenSource ?? TranslationLanguage.detect(text) else {
            output = text
            languages = nil
            isTranslating = false
            return
        }
        let pair = LanguagePair(source: source, target: chosenTarget ?? source.defaultTarget)
        languages = pair
        isTranslating = true
        let delay = Duration.milliseconds(provider == .local ? 300 : 800)

        task = Task {
            do {
                try await Task.sleep(for: delay)
                // Unfinished pinyin isn't text yet.
                while Self.isComposing { try await Task.sleep(for: .milliseconds(200)) }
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
        if provider != .local {
            guard let translator = try onlineTranslator(for: provider) else { throw Problem.needsKey }
            return try await translator.translate(text, from: pair.source, to: pair.target)
        }
        do {
            return try await Self.translateLocally(text, pair)
        } catch TranslationError.notInstalled {
            languagePack = pair
            throw Problem.needsLanguagePack
        } catch TranslationError.unsupportedLanguagePairing {
            throw TranslationFailure(
                message: "本地翻译不支持从\(pair.source.name)到\(pair.target.name)，请换用其他翻译服务")
        }
    }

    private nonisolated static func translateLocally(
        _ text: String, _ pair: LanguagePair
    ) async throws -> String {
        let session = TranslationSession(
            installedSource: pair.source.locale, target: pair.target.locale)
        return try await session.translate(text).targetText
    }

    private func onlineTranslator(for provider: TranslationProvider) throws -> OnlineTranslator? {
        guard let key = try keys[provider] ?? APIKeychain.key(for: provider) else { return nil }
        keys[provider] = key
        return OnlineTranslator(provider: provider, model: model(for: provider), apiKey: key)
    }
}

extension TranslateStore.Problem: Error {}
