import SwiftUI
import Translation

struct TranslateSettings: View {
    let store: TranslateStore

    var body: some View {
        Section {
            LanguagePackRow(store: store)
            DictionaryRow()
        } footer: {
            if !store.isShown {
                Text("翻译没有显示在菜单栏里，可以在「通用」里打开。")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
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

private struct DictionaryRow: View {
    @State private var isInstalled: Bool?

    var body: some View {
        LabeledContent {
            switch isInstalled {
            case true?: Text("已下载")
            case false?: Button("打开「词典」…", action: openDictionary)
            case nil: ProgressView().controlSize(.small)
            }
        } label: {
            Text("英汉词典")
            Text("翻译词和短语时，在译文下面显示义项、例句和同义词。在「词典」app 的设置里勾选「牛津英汉汉英词典」就会下载。")
        }
        .task { await update() }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            Task { await update() }
        }
    }

    private func update() async { isInstalled = await SystemDictionary.shared.isInstalled }

    private func openDictionary() {
        NSWorkspace.shared.open(URL(filePath: "/System/Applications/Dictionary.app"))
    }
}
