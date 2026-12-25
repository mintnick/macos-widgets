import SwiftUI
import Translation

struct TranslateSettings: View {
    @Bindable var store: TranslateStore

    var body: some View {
        Section("翻译") {
            Picker("翻译服务", selection: $store.provider) {
                ForEach(TranslationProvider.allCases, id: \.self) { Text($0.name) }
            }
            switch store.provider {
            case .local:
                LanguagePackRow(store: store)
            case .chatGPT, .claude:
                // A new identity, so that one service's key is never left in the other's field.
                APIKeyRows(store: store, provider: store.provider).id(store.provider)
            }
        }
        .disabled(!store.isShown)
    }
}

private struct LanguagePackRow: View {
    let store: TranslateStore
    @State private var status: LanguageAvailability.Status?
    @State private var download: TranslationSession.Configuration?
    @State private var errorMessage: String?

    private var pair: TranslateStore.LanguagePair { store.languagePack }

    var body: some View {
        LabeledContent {
            switch status {
            case .installed: Text("已下载")
            case .supported: Button("下载…", action: startDownload)
            case .unsupported: Text("不支持")
            default: ProgressView().controlSize(.small)
            }
        } label: {
            Text("\(pair.source.name)和\(pair.target.name)语言包")
            Text("免费，在本机翻译，文字不会上传。每种语言只需下载一次，也可以在「系统设置 › 通用 › 语言与地区 › 翻译语言」里管理。")
            if let errorMessage { Text(errorMessage).foregroundStyle(.red) }
        }
        .task(id: pair.source.rawValue + pair.target.rawValue) { await updateStatus() }
        // The download may also finish in System Settings.
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            Task { await updateStatus() }
        }
        // `@Sendable` keeps the session off the main actor, which it can't be handed to safely.
        .translationTask(download) { @Sendable session in
            do {
                try await session.prepareTranslation()
                await finishDownload(errorMessage: nil)
            } catch {
                await finishDownload(errorMessage: "下载失败：\(error.localizedDescription)")
            }
        }
    }

    private func finishDownload(errorMessage: String?) async {
        self.errorMessage = errorMessage
        await updateStatus()
    }

    private func startDownload() {
        errorMessage = nil
        let new = TranslationSession.Configuration(
            source: pair.source.locale, target: pair.target.locale)
        if download?.source == new.source, download?.target == new.target {
            download?.invalidate()
        } else {
            download = new
        }
    }

    private func updateStatus() async {
        let old = status
        status = await LanguageAvailability().status(from: pair.source.locale, to: pair.target.locale)
        if status == .installed, old != nil, old != .installed { store.translateSoon() }
    }
}

private struct APIKeyRows: View {
    let store: TranslateStore
    let provider: TranslationProvider

    private enum Check: Equatable {
        case testing, passed
        case failed(String)
    }

    @State private var key = ""
    @State private var hasKey = false
    @State private var check: Check?

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            ForEach(Array(provider.setupSteps.enumerated()), id: \.offset) { index, step in
                Text("\(index + 1). \(Text(.init(step)))")
            }
            Text(provider.setupNote).font(.caption).foregroundStyle(.secondary)
        }

        LabeledContent("API key") {
            if hasKey {
                Text("已保存在钥匙串")
                Button("删除", action: deleteKey)
            } else {
                SecureField("API key", text: $key, prompt: Text(provider.keyPrompt))
                    .labelsHidden()
                    .onSubmit(saveKey)
                Button("保存", action: saveKey).disabled(trimmedKey.isEmpty)
            }
        }
        .onAppear { hasKey = APIKeychain.hasKey(for: provider) }

        Picker("模型", selection: Binding(
            get: { store.model(for: provider) },
            set: {
                store.setModel($0, for: provider)
                check = nil
            }
        )) {
            ForEach(provider.models, id: \.id) { Text($0.name) }
        }

        LabeledContent {
            Button("测试", action: test).disabled(!hasKey || check == .testing)
        } label: {
            switch check {
            case nil: Text("检查能否使用")
            case .testing: Text("正在测试…")
            case .passed: Text("可以使用").foregroundStyle(.green)
            case .failed(let message): Text(message).foregroundStyle(.red).textSelection(.enabled)
            }
        }
    }

    private var trimmedKey: String { key.trimmingCharacters(in: .whitespacesAndNewlines) }

    private func saveKey() {
        guard !trimmedKey.isEmpty else { return }
        do {
            try store.saveKey(trimmedKey, for: provider)
            key = ""
            hasKey = true
            test()
        } catch {
            check = .failed(error.localizedDescription)
        }
    }

    private func deleteKey() {
        do {
            try store.deleteKey(for: provider)
            hasKey = false
            check = nil
        } catch {
            check = .failed(error.localizedDescription)
        }
    }

    private func test() {
        check = .testing
        Task {
            do {
                try await store.test(provider)
                check = .passed
            } catch {
                check = .failed(error.localizedDescription)
            }
        }
    }
}

private extension TranslationProvider {
    /// Markdown.
    var setupSteps: [String] {
        switch self {
        case .local: []
        case .chatGPT: [
            "在 [OpenAI 平台](https://platform.openai.com/settings/organization/billing/overview)登录并充值",
            "[创建 API key](https://platform.openai.com/api-keys) 并复制",
            "粘贴到下面，点「保存」",
        ]
        case .claude: [
            "在 [Claude 平台](https://platform.claude.com/settings/billing)登录并充值",
            "[创建 API key](https://platform.claude.com/settings/keys) 并复制",
            "粘贴到下面，点「保存」",
        ]
        }
    }

    var setupNote: String {
        switch self {
        case .local: ""
        case .chatGPT: "按用量收费，和 ChatGPT 订阅分开计费。输入的文字会发送给 OpenAI。"
        case .claude: "按用量收费，和 Claude 订阅分开计费。输入的文字会发送给 Anthropic。"
        }
    }

    var keyPrompt: String { self == .claude ? "sk-ant-…" : "sk-…" }
}
