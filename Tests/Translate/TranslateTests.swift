import Foundation
import Testing

struct TranslateTests {
    @Test(arguments: [
        ("你好", TranslationLanguage.chinese),
        ("天气", .chinese),
        ("这个方案先放一放，等下周再说。", .chinese),
        ("謝謝", .traditionalChinese),
        ("帮我 review 一下这个 PR", .chinese),
        ("這個問題還沒有解決", .traditionalChinese),
        ("hello", .english),
        ("under", .english),
        ("in the meantime", .english),
        ("call it a day", .english),
        ("vice versa et al", .english),
        ("state of the art", .english),
        ("a la carte menu", .english),
        ("s'il vous plaît", .french),
        ("buenos días", .spanish),
        ("auf Wiedersehen, bis morgen", .german),
        ("What does 你好 mean in English?", .english),
        ("The market closed early today.", .english),
        ("今日はいい天気ですね", .japanese),
        ("안녕하세요", .korean),
        ("Où est la bibliothèque la plus proche ?", .french),
        ("Ich habe heute leider keine Zeit.", .german),
        ("Привет, как дела?", .russian),
    ])
    func detectsLanguage(text: String, expected: TranslationLanguage) {
        #expect(TranslationLanguage.detect(text) == expected)
    }

    @Test func ignoresTextWithoutWords() {
        #expect(TranslationLanguage.detect("123 + 456") == nil)
    }

    @Test func picksTarget() {
        #expect(TranslationLanguage.chinese.defaultTarget == .english)
        #expect(TranslationLanguage.traditionalChinese.defaultTarget == .english)
        #expect(TranslationLanguage.english.defaultTarget == .chinese)
        #expect(TranslationLanguage.japanese.defaultTarget == .chinese)
    }
}
