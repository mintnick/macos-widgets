import SwiftUI

/// As tall as its content, up to a limit; then it scrolls.
struct DictionaryView: View {
    let result: DictionaryResult
    @State private var contentHeight: CGFloat = 0

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 8) {
                ForEach(result.entries, id: \.self) { EntryView(entry: $0) }
                if !result.synonyms.isEmpty {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("同义词").font(.caption).foregroundStyle(.secondary)
                        Text(result.synonyms.joined(separator: "、"))
                    }
                }
            }
            .font(.system(size: 14))
            .textSelection(.enabled)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 5)
            .onGeometryChange(for: CGFloat.self, of: \.size.height) { contentHeight = $0 }
        }
        .frame(height: min(contentHeight, 220))
        // Starts at the top again for each new text.
        .id(result.entries)
    }
}

private struct EntryView: View {
    let entry: DictionaryEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            if let pronunciation = entry.pronunciation {
                Text("\(entry.headword) \(Text(pronunciation).foregroundStyle(.secondary))")
            }
            ForEach(entry.groups, id: \.self) { group in
                VStack(alignment: .leading, spacing: 3) {
                    if let partOfSpeech = group.partOfSpeech {
                        Text(Self.partsOfSpeech[partOfSpeech] ?? partOfSpeech)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    ForEach(group.senses, id: \.self) { SenseView(sense: $0) }
                }
            }
        }
    }

    private static let partsOfSpeech = [
        "noun": "名词", "proper noun": "专有名词", "plural noun": "复数名词", "pronoun": "代词",
        "verb": "动词", "transitive verb": "及物动词", "intransitive verb": "不及物动词",
        "reflexive verb": "反身动词", "auxiliary verb": "助动词", "modal verb": "情态动词",
        "adjective": "形容词", "adverb": "副词", "preposition": "介词", "conjunction": "连词",
        "determiner": "限定词", "definite article": "定冠词", "indefinite article": "不定冠词",
        "exclamation": "感叹词", "interjection": "感叹词", "abbreviation": "缩写", "number": "数词",
        "numeral": "数词", "measure word": "量词", "prefix": "前缀", "suffix": "后缀",
    ]
}

private struct SenseView: View {
    let sense: DictionaryEntry.Sense

    var body: some View {
        VStack(alignment: .leading, spacing: 1) {
            if let hint = sense.hint {
                Text("\(sense.translation) \(Text(hint).font(.caption).foregroundStyle(.secondary))")
            } else {
                Text(sense.translation)
            }
            if let example = sense.example {
                Text([example, sense.exampleTranslation].compactMap(\.self).joined(separator: "  "))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }
}
