import Foundation

enum TranslationProvider: String, CaseIterable, Sendable {
    case local
    case chatGPT
    case claude

    struct Model: Hashable, Sendable {
        let id: String
        let name: String
    }

    var name: String {
        switch self {
        case .local: "本地翻译"
        case .chatGPT: "ChatGPT"
        case .claude: "Claude"
        }
    }

    /// The first one is the default.
    var models: [Model] {
        switch self {
        case .local: []
        case .chatGPT: [
            Model(id: "gpt-6.1-terra", name: "GPT-6.1 Terra（均衡）"),
            Model(id: "gpt-6-luna", name: "GPT-6 Luna（最便宜）"),
            Model(id: "gpt-6.2-sol", name: "GPT-6.2 Sol（质量更高）"),
        ]
        case .claude: [
            Model(id: "claude-opus-5-6", name: "Opus 5.6（质量最高）"),
            Model(id: "claude-sonnet-5-6", name: "Sonnet 5.6（均衡）"),
            Model(id: "claude-haiku-5-5", name: "Haiku 5.5（最便宜）"),
        ]
        }
    }
}
