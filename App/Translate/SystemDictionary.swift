import Foundation

struct DictionaryResult: Equatable, Sendable {
    var entries: [DictionaryEntry] = []
    var synonyms: [String] = []

    var isEmpty: Bool { entries.isEmpty && synonyms.isEmpty }
}

/// Looks words up in the dictionaries of the Dictionary app.
///
/// The public API searches every dictionary and returns plain text ("apple" finds the company),
/// so this uses the undocumented functions behind it. If macOS drops them, nothing is found.
actor SystemDictionary {
    static let shared = SystemDictionary()

    private typealias CopyDictionaries = @convention(c) () -> Unmanaged<CFSet>?
    private typealias GetString = @convention(c) (CFTypeRef) -> Unmanaged<CFString>?
    private typealias CopyRecords =
        @convention(c) (CFTypeRef, CFString, CFIndex, CFIndex) -> Unmanaged<CFArray>?
    private typealias CopyData = @convention(c) (CFTypeRef, CFIndex) -> Unmanaged<CFString>?

    private static func function<T>(_ name: String, as type: T.Type) -> T? {
        let library = dlopen(
            "/System/Library/Frameworks/CoreServices.framework/Frameworks/DictionaryServices.framework/DictionaryServices",
            RTLD_LAZY)
        return dlsym(library, name).map { unsafeBitCast($0, to: type) }
    }

    private let copyDictionaries = function("DCSCopyAvailableDictionaries", as: CopyDictionaries.self)
    private let getIdentifier = function("DCSDictionaryGetIdentifier", as: GetString.self)
    private let copyRecords = function("DCSCopyRecordsForSearchString", as: CopyRecords.self)
    private let getHeadword = function("DCSRecordGetHeadword", as: GetString.self)
    private let copyData = function("DCSRecordCopyData", as: CopyData.self)

    private enum Name {
        static let englishChinese = "com.apple.dictionary.zh_CN-en.OCD"
        static let englishSynonyms = "com.apple.dictionary.OAWT"
        static let chineseSynonyms = "com.apple.dictionary.zh_CN.thes"
    }

    /// Whether the English–Chinese dictionary has been downloaded.
    var isInstalled: Bool { !pages(for: "word", in: Name.englishChinese).isEmpty }

    /// Only between English and Chinese.
    func lookUp(
        _ text: String, from source: TranslationLanguage, to target: TranslationLanguage
    ) -> DictionaryResult {
        switch (source, target) {
        case (.english, .chinese):
            return DictionaryResult(
                entries: englishEntries(text),
                synonyms: synonyms(of: text, in: Name.englishSynonyms))
        case (.chinese, .english), (.traditionalChinese, .english):
            let text = text.applyingTransform(StringTransform("Hant-Hans"), reverse: false) ?? text
            return DictionaryResult(
                entries: pages(for: text, in: Name.englishChinese).compactMap(\.entry),
                synonyms: synonyms(of: text, in: Name.chineseSynonyms))
        default:
            return DictionaryResult()
        }
    }

    private func englishEntries(_ text: String) -> [DictionaryEntry] {
        let words = text.split(whereSeparator: \.isWhitespace).map(String.init)
        let pages = pages(for: text, in: Name.englishChinese)
        guard words.count > 1 else {
            // "running" also finds "run"; its own entry goes first.
            let (own, others) = (pages.filter { isEntry($0, for: text) }, pages.filter { !isEntry($0, for: text) })
            return Array((own + others).compactMap(\.entry).uniqued().prefix(3))
        }
        // The page found for a phrase may be that of one of its words.
        let own = pages.filter { isEntry($0, for: text) }
        if !own.isEmpty { return own.compactMap(\.entry) }
        guard words.count <= 6 else { return [] }
        // The longest word is the most likely to have the phrase in its entry.
        for word in words.sorted(by: { $0.count > $1.count }) {
            for page in self.pages(for: word, in: Name.englishChinese) {
                if let entry = page.phrase(text) { return [entry] }
            }
        }
        return []
    }

    private func isEntry(_ page: DictionaryPage, for text: String) -> Bool {
        page.headword.caseInsensitiveCompare(text) == .orderedSame
    }

    private func synonyms(of text: String, in dictionary: String) -> [String] {
        pages(for: text, in: dictionary).first?.synonyms(of: text) ?? []
    }

    private func pages(for text: String, in dictionary: String) -> [DictionaryPage] {
        guard let getHeadword, let copyRecords, let copyData, let dictionary = find(dictionary),
            let records = copyRecords(dictionary, text as CFString, 0, 0)?.takeRetainedValue() as? [CFTypeRef]
        else { return [] }
        let isLatin = text.allSatisfy(\.isASCII)
        return records.compactMap { record in
            // Chinese headwords are followed by their pinyin, so "run" also finds 润 (rùn).
            // English ones may differ from the text: "apples" finds "apple".
            let headword = getHeadword(record)?.takeUnretainedValue() as String? ?? ""
            let isMatch = isLatin
                ? !headword.contains(/\p{Han}/)
                : headword.components(separatedBy: "  ")[0] == text
            guard isMatch, let page = copyData(record, 0)?.takeRetainedValue() as String? else { return nil }
            return DictionaryPage(page)
        }
    }

    private func find(_ identifier: String) -> CFTypeRef? {
        guard let copyDictionaries, let getIdentifier,
            let dictionaries = copyDictionaries()?.takeRetainedValue() as NSSet?
        else { return nil }
        return dictionaries.allObjects.map { $0 as CFTypeRef }.first {
            getIdentifier($0)?.takeUnretainedValue() as String? == identifier
        }
    }
}
