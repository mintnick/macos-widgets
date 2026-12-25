import Foundation
import NaturalLanguage

enum TranslationLanguage: String, CaseIterable, Sendable {
    case chinese = "zh-Hans"
    case traditionalChinese = "zh-Hant"
    case english = "en"
    case japanese = "ja"
    case korean = "ko"
    case french = "fr"
    case german = "de"
    case spanish = "es"
    case italian = "it"
    case portuguese = "pt"
    case russian = "ru"
    case ukrainian = "uk"
    case dutch = "nl"
    case polish = "pl"
    case turkish = "tr"
    case arabic = "ar"
    case hindi = "hi"
    case thai = "th"
    case vietnamese = "vi"
    case indonesian = "id"

    var name: String {
        switch self {
        case .chinese: "简体中文"
        case .traditionalChinese: "繁体中文"
        case .english: "英文"
        case .japanese: "日文"
        case .korean: "韩文"
        case .french: "法文"
        case .german: "德文"
        case .spanish: "西班牙文"
        case .italian: "意大利文"
        case .portuguese: "葡萄牙文"
        case .russian: "俄文"
        case .ukrainian: "乌克兰文"
        case .dutch: "荷兰文"
        case .polish: "波兰文"
        case .turkish: "土耳其文"
        case .arabic: "阿拉伯文"
        case .hindi: "印地文"
        case .thai: "泰文"
        case .vietnamese: "越南文"
        case .indonesian: "印尼文"
        }
    }

    /// Used in the prompts for ChatGPT and Claude.
    var englishName: String {
        switch self {
        case .chinese: "Simplified Chinese"
        case .traditionalChinese: "Traditional Chinese"
        default: Locale(identifier: "en").localizedString(forLanguageCode: rawValue) ?? rawValue
        }
    }

    var locale: Locale.Language { Locale.Language(identifier: rawValue) }

    /// Chinese goes to English, everything else to Chinese.
    var defaultTarget: TranslationLanguage {
        self == .chinese || self == .traditionalChinese ? .english : .chinese
    }

    /// Nil when the text has no words, such as only digits.
    static func detect(_ text: String) -> TranslationLanguage? {
        var han = 0, kana = 0
        for scalar in text.unicodeScalars {
            switch scalar.value {
            case 0x4E00...0x9FFF, 0x3400...0x4DBF, 0x20000...0x323AF: han += 1
            case 0x3041...0x3096, 0x30A1...0x30FA: kana += 1
            default: break
            }
        }
        let latinWords = text.matches(of: /\p{Latin}+/).count

        // The recognizer often takes short Chinese for Japanese, and is thrown by English words
        // in a Chinese sentence, so the script decides here.
        if han + kana > 0, han + kana >= latinWords {
            if kana > 0 { return .japanese }
            return isTraditional(text) ? .traditionalChinese : .chinese
        }
        guard text.contains(where: \.isLetter) else { return nil }
        // A word or two is too little to tell Latin-script languages apart.
        if latinWords > 0, latinWords <= 2, text.allSatisfy(\.isASCII) { return .english }
        return recognize(text) ?? .english
    }

    /// Whether more characters change when converted to simplified than to traditional.
    private static func isTraditional(_ text: String) -> Bool {
        func changes(_ transform: String) -> Int {
            guard let converted = text.applyingTransform(StringTransform(transform), reverse: false)
            else { return 0 }
            return zip(text, converted).count { $0 != $1 }
        }
        return changes("Hant-Hans") > changes("Hans-Hant")
    }

    private static func recognize(_ text: String) -> TranslationLanguage? {
        let recognizer = NLLanguageRecognizer()
        recognizer.languageConstraints = allCases.map { NLLanguage($0.rawValue) }
        recognizer.processString(text)
        return recognizer.dominantLanguage.flatMap { TranslationLanguage(rawValue: $0.rawValue) }
    }
}
