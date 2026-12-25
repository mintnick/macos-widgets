import SwiftUI

struct TranslatePanel: View {
    @Bindable var store: TranslateStore
    let showSettings: () -> Void
    @FocusState private var isInputFocused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                LanguagePicker(
                    label: "原文语言", choice: $store.chosenSource, automatic: store.languages?.source)
                Spacer()
                Button("清空", systemImage: "xmark.circle.fill") {
                    store.input = ""
                    isInputFocused = true
                }
                .disabled(store.input.isEmpty)
            }
            TextEditor(text: $store.input)
                .font(.body)
                .scrollContentBackground(.hidden)
                .focused($isInputFocused)
                .frame(height: 100)

            Divider()

            HStack {
                LanguagePicker(
                    label: "译文语言", choice: $store.chosenTarget, automatic: store.languages?.target)
                Spacer()
                if store.isTranslating { ProgressView().controlSize(.mini) }
                Button("复制译文", systemImage: "doc.on.doc", action: store.copyOutput)
                    .disabled(store.output.isEmpty)
            }
            ScrollView {
                Group {
                    if let problem = store.problem {
                        ProblemView(problem: problem, store: store, showSettings: showSettings)
                    } else {
                        Text(store.output).textSelection(.enabled)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                // Lines up with the text in the editor above.
                .padding(.horizontal, 5)
            }
            .frame(height: 100)

            Divider()

            HStack {
                Picker("翻译服务", selection: $store.provider) {
                    ForEach(TranslationProvider.allCases, id: \.self) { Text($0.name) }
                }
                .labelsHidden()
                .fixedSize()
                Spacer()
                Button("设置", systemImage: "gearshape", action: showSettings)
            }
        }
        .labelStyle(.iconOnly)
        .buttonStyle(.borderless)
        .controlSize(.small)
        .padding(12)
        .frame(width: 340)
        .onAppear { isInputFocused = true }
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.didBecomeKeyNotification)) { _ in
            isInputFocused = true
        }
    }
}

private struct LanguagePicker: View {
    let label: String
    @Binding var choice: TranslationLanguage?
    let automatic: TranslationLanguage?

    var body: some View {
        Picker(label, selection: $choice) {
            Text(automatic.map { "自动（\($0.name)）" } ?? "自动").tag(TranslationLanguage?.none)
            Divider()
            ForEach(TranslationLanguage.allCases, id: \.self) {
                Text($0.name).tag(TranslationLanguage?.some($0))
            }
        }
        .labelsHidden()
        .fixedSize()
    }
}

private struct ProblemView: View {
    let problem: TranslateStore.Problem
    let store: TranslateStore
    let showSettings: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            switch problem {
            case .failed(let message):
                Text(message).foregroundStyle(.red).textSelection(.enabled)
                Button("重试", action: store.translateSoon)
            case .needsKey:
                Text("使用 \(store.provider.name) 需要先填写 API key。").foregroundStyle(.secondary)
                Button("去设置…", action: showSettings)
            case .needsLanguagePack:
                Text("本地翻译需要先下载语言包。").foregroundStyle(.secondary)
                Button("去下载…", action: showSettings)
            }
        }
        .buttonStyle(.link)
    }
}
