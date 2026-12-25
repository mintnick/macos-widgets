import Foundation

/// A word or phrase from the Oxford English–Chinese dictionary that comes with macOS.
struct DictionaryEntry: Hashable, Sendable {
    struct Sense: Hashable, Sendable {
        /// Tells the senses apart, such as "admit defeat".
        var hint: String?
        var translation: String
        var example: String?
        var exampleTranslation: String?
    }

    struct Group: Hashable, Sendable {
        var partOfSpeech: String?
        var senses: [Sense]
    }

    var headword: String
    var pronunciation: String?
    var groups: [Group]

    /// Nil when there is nothing to show.
    init?(headword: String, pronunciation: String? = nil, groups: [Group]) {
        guard groups.contains(where: { !$0.senses.isEmpty }) else { return nil }
        self.headword = headword
        self.pronunciation = pronunciation
        self.groups = groups
    }
}

/// Reads the XHTML of the macOS dictionaries. The meaning is in the class names.
struct DictionaryPage {
    private let root: Node

    init?(_ xhtml: String) {
        guard let document = try? XMLDocument(xmlString: xhtml, options: .nodeLoadExternalEntitiesNever),
            let root = document.rootElement()
        else { return nil }
        self.root = Node(root)
    }

    var headword: String { root.first("hw")?.text ?? "" }

    var entry: DictionaryEntry? {
        // Phrasal verbs have their own sections, found by `phrase`.
        let pronunciations = root.all("ph", outside: "pvsec")
        let american = pronunciations.first { $0.dialect == "AmE" }
        return .init(
            headword: headword,
            pronunciation: (american ?? pronunciations.first)?.text,
            groups: groups(in: root))
    }

    /// Most phrases have no entries of their own; they are inside the entries of their words, as
    /// phrasal verbs or examples.
    func phrase(_ phrase: String) -> DictionaryEntry? {
        let key = Self.phraseKey(phrase)
        let section = root.all("pvsec").first { $0.first("pv").map { Self.phraseKey($0.text) } == key }
        if let section, let entry = DictionaryEntry(headword: phrase, groups: groups(in: section)) {
            return entry
        }
        let senses = root.all("exg").compactMap { example -> DictionaryEntry.Sense? in
            guard let source = example.first("ex") ?? example.first("con"),
                Self.phraseKey(source.text) == key,
                let translation = example.first("trans")
            else { return nil }
            return .init(translation: translation.text)
        }
        return .init(headword: phrase, groups: [.init(senses: Array(senses.uniqued().prefix(4)))])
    }

    /// The first few synonyms of each sense, from a thesaurus.
    func synonyms(of text: String) -> [String] {
        let isHeadword = !text.contains(" ") || headword.caseInsensitiveCompare(text) == .orderedSame
        let key = Self.phraseKey(text)
        let lists = isHeadword
            ? root.all("synList", outside: "subEntry")
            : root.all("subEntry").first { $0.first("l").map { Self.phraseKey($0.text) } == key }?
                .all("synList") ?? []
        let senses = lists.map { list in
            list.all("syn").map { ($0.first("l") ?? $0).text }.filter { !$0.isEmpty }
        }
        return Array(senses.flatMap { $0.prefix(senses.count == 1 ? 8 : 4) }.uniqued().prefix(10))
    }

    private func groups(in node: Node) -> [DictionaryEntry.Group] {
        let outside = node.classes.contains("pvsec") ? nil : "pvsec"
        return node.all("gramb", outside: outside).compactMap { group in
            let senses = group.all("semb", outside: outside)
            let read = (senses.isEmpty ? [group] : senses).compactMap(sense)
            guard !read.isEmpty else { return nil }
            return .init(partOfSpeech: group.first("ps")?.text, senses: Array(read.prefix(4)))
        }
    }

    private func sense(_ node: Node) -> DictionaryEntry.Sense? {
        func translations(_ node: Node, outside: String? = nil) -> [String] {
            node.all("trans", outside: outside)
                .filter { !$0.classes.contains("ty_pinyin") }
                .map(\.text).filter { !$0.isEmpty }.uniqued()
        }
        let examples = node.all("exg")
        var main = translations(node, outside: "exg")
        // Some senses are only given through a pattern, such as "to look forward to sth".
        if main.isEmpty, let pattern = examples.first(where: { $0.first("con") != nil }) {
            main = translations(pattern)
        }
        guard !main.isEmpty else { return nil }
        let example = examples.first { $0.first("con") == nil && $0.first("ex") != nil }
        return .init(
            hint: node.all("ind", outside: "exg").first?.text,
            translation: main.prefix(4).joined(separator: "；"),
            example: example?.first("ex")?.text,
            exampleTranslation: example.flatMap { translations($0).first })
    }

    /// "to be a piece of cake" and "piece of cake" are the same phrase, and so are
    /// "to get rid of sb/sth" and "get rid of".
    static func phraseKey(_ phrase: String) -> String {
        var words = phrase.lowercased().replacing("’", with: "'")
            .components(separatedBy: CharacterSet.letters.union(["'", "-"]).inverted)
            .filter { !$0.isEmpty }[...]
        while words.count > 1, ["to", "be", "a", "an", "the"].contains(words.first) { words.removeFirst() }
        while words.count > 1, ["sth", "sb"].contains(words.last) { words.removeLast() }
        return words.joined(separator: " ")
    }
}

/// The parts of the XML that matter, because searching the XML itself takes seconds for the
/// longest entries.
private struct Node {
    let classes: [String]
    let dialect: String?
    let children: [Node]
    /// Without the numbers and separators, which are marked `gp`.
    let text: String

    init(_ element: XMLElement) {
        classes = element.attribute(forName: "class")?.stringValue?.components(separatedBy: " ") ?? []
        dialect = element.attribute(forName: "dialect")?.stringValue
        var children: [Node] = []
        var text = ""
        for child in element.children ?? [] {
            if let element = child as? XMLElement {
                let node = Node(element)
                children.append(node)
                if !node.classes.contains("gp") { text += node.rawText }
            } else {
                text += child.stringValue ?? ""
            }
        }
        self.children = children
        rawText = text
        self.text = text.split(whereSeparator: \.isWhitespace).joined(separator: " ")
    }

    private let rawText: String

    /// The outermost nodes of a class, in order.
    func all(_ name: String, outside excluded: String? = nil) -> [Node] {
        children.flatMap { child -> [Node] in
            if child.classes.contains(name) { return [child] }
            if let excluded, child.classes.contains(excluded) { return [] }
            return child.all(name, outside: excluded)
        }
    }

    func first(_ name: String) -> Node? { all(name).first }
}

extension Sequence where Element: Hashable {
    func uniqued() -> [Element] {
        var seen = Set<Element>()
        return filter { seen.insert($0).inserted }
    }
}
