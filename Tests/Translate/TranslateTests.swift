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

    private func translator(_ provider: TranslationProvider, _ model: String? = nil) -> OnlineTranslator {
        OnlineTranslator(provider: provider, model: model ?? provider.models[0].id, apiKey: "test-key")
    }

    private func body(_ request: URLRequest) throws -> [String: Any] {
        let data = try #require(request.httpBody)
        return try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
    }

    @Test func buildsClaudeRequest() throws {
        let request = try translator(.claude).request(for: "你好", from: .chinese, to: .english)
        #expect(request.url?.host() == "api.anthropic.com")
        #expect(request.value(forHTTPHeaderField: "x-api-key") == "test-key")
        #expect(request.value(forHTTPHeaderField: "anthropic-beta") != nil)
        let body = try body(request)
        #expect(body["fallbacks"] as? String == "default")
        #expect((body["system"] as? String)?.contains("from Simplified Chinese into English") == true)

        let haiku = try translator(.claude, "claude-haiku-5-5").request(for: "a", from: .english, to: .chinese)
        #expect(haiku.value(forHTTPHeaderField: "anthropic-beta") == nil)
        #expect(try self.body(haiku)["fallbacks"] == nil)
    }

    @Test func buildsChatGPTRequest() throws {
        let request = try translator(.chatGPT).request(for: "bonjour", from: .french, to: .chinese)
        #expect(request.url?.host() == "api.openai.com")
        #expect(request.value(forHTTPHeaderField: "Authorization") == "Bearer test-key")
        let body = try body(request)
        #expect((body["instructions"] as? String)?.contains("from French into Simplified Chinese") == true)
        #expect(body["store"] as? Bool == false)
    }

    @Test func readsReplies() throws {
        let claude = #"{"stop_reason":"end_turn","content":[{"type":"thinking","thinking":""},{"type":"text","text":"Hello\n"}]}"#
        #expect(try translator(.claude).parse(Data(claude.utf8), status: 200) == "Hello")
        let openAI = #"{"status":"completed","output":[{"type":"reasoning","summary":[]},{"type":"message","content":[{"type":"output_text","text":"你好"}]}]}"#
        #expect(try translator(.chatGPT).parse(Data(openAI.utf8), status: 200) == "你好")
    }

    @Test(arguments: [
        (200, #"{"stop_reason":"refusal","content":[]}"#, "拒绝"),
        (200, #"{"stop_reason":"max_tokens","content":[{"type":"text","text":"Hel"}]}"#, "不完整"),
        (401, #"{"error":{"message":"invalid x-api-key"}}"#, "API key 无效"),
        (400, #"{"error":{"message":"credit balance is too low"}}"#, "credit balance is too low"),
        (502, "<html>", "502"),
    ])
    func reportsFailures(status: Int, reply: String, expected: String) {
        let error = #expect(throws: TranslationFailure.self) {
            try translator(.claude).parse(Data(reply.utf8), status: status)
        }
        #expect(error?.message.contains(expected) == true)
    }
}
