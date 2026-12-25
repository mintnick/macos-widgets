import Foundation
import Testing

/// The pages here are made up, in the format of the macOS dictionaries.
struct DictionaryPageTests {
    private func page(_ body: String) throws -> DictionaryPage {
        try #require(DictionaryPage("""
            <?xml version="1.0" encoding="UTF-8"?>
            <html xmlns:d="http://www.apple.com/DTDs/DictionaryService-1.0.rng"><body><d:entry>\(body)</d:entry></body></html>
            """))
    }

    private let bake = """
        <span class="hwg"><span class="hw">bake </span>
        <span class="ph" dialect="BrE">beɪk</span><span class="gp">, </span><span class="ph" dialect="AmE">beik</span></span>
        <span class="gramb x"><span class="ps">verb </span>
          <span class="semb"><span class="gp sn">① </span><span class="trg"><span class="ind"><span class="gp">(</span>cook<span class="gp">) </span></span>
            <span class="trans">烤 </span><span class="trans ty_pinyin">kǎo</span></span>
            <span class="exg"><span class="ex">we bake bread </span><span class="trg"><span class="trans">我们烤面包 </span></span></span>
            <span class="exg"><span class="ex">to be a baked cake </span><span class="trg"><span class="trans">很容易</span></span></span></span>
          <span class="semb"><span class="exg"><span class="con">to bake for sb<span class="gp">; </span></span><span class="trg"><span class="trans">为某人烘焙</span></span></span></span>
        </span>
        <span class="pvsec"><span class="pvg"><span class="pv">bake up</span></span>
          <span class="gramb"><span class="ps">verb </span><span class="semb"><span class="trg"><span class="trans">编造</span></span></span></span></span>
        """

    @Test func readsEntry() throws {
        let entry = try #require(try page(bake).entry)
        #expect(entry.headword == "bake")
        #expect(entry.pronunciation == "beik")
        // Without the phrasal verb.
        #expect(entry.groups == [
            .init(partOfSpeech: "verb", senses: [
                .init(hint: "cook", translation: "烤", example: "we bake bread", exampleTranslation: "我们烤面包"),
                .init(translation: "为某人烘焙"),
            ])
        ])
    }

    @Test func findsPhrases() throws {
        let page = try page(bake)
        #expect(page.phrase("Bake up")?.groups.first?.senses.first?.translation == "编造")
        #expect(page.phrase("a baked cake")?.groups.first?.senses.first?.translation == "很容易")
        #expect(page.phrase("bake for")?.groups.first?.senses.first?.translation == "为某人烘焙")
        #expect(page.phrase("bake off") == nil)
    }

    @Test func readsSynonyms() throws {
        let page = try page("""
            <span class="hw">bake </span>
            <span class="synList"><span class="syn">cook<span class="gp">, </span></span><span class="syn">roast</span></span>
            <span class="subEntry"><span class="l">bake up </span><span class="synList"><span class="syn">invent</span></span></span>
            """)
        #expect(page.synonyms(of: "bake") == ["cook", "roast"])
        #expect(page.synonyms(of: "bake up") == ["invent"])
        #expect(page.synonyms(of: "bake off") == [])
    }

    @Test func rejectsPagesWithoutMeaning() throws {
        #expect(try page("<span class=\"hw\">bake</span>").entry == nil)
        #expect(DictionaryPage("not xml") == nil)
    }
}
