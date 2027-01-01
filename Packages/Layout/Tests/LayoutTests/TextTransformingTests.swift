import StyleOutput
import Testing

@testable import Layout

/// `text-transform` on the text of an inline formatting context. The cases that name a file are
/// from web-platform-tests 81d7e265, `css/css-text/text-transform/`.
@Suite struct TextTransformingTests {
  private func transformed(_ text: String, _ keywords: String...) throws -> String {
    let transform = try #require(TextTransform(keywords: keywords))
    var transforming = TextTransforming()
    return transforming.apply(transform, to: sourced(text)).text
  }

  private func sourced(_ text: String) -> SourcedText {
    var collapsing = WhiteSpaceCollapsing()
    return collapsing.process(text, collapse: .preserve)
  }

  @Test(arguments: [
    ("straße", "STRASSE"), ("ﬃ", "FFI"), ("i", "I"), ("ŉ", "ʼN"), ("𐐨", "𐐀"), ("ⓐ", "Ⓐ"),
  ])
  func uppercases(text: String, expected: String) throws {
    #expect(try transformed(text, "uppercase") == expected)
  }

  /// `text-transform-upperlower-038.html` and its neighbors.
  @Test(arguments: [
    ("ΟΔΥΣΣΕΥΣ", "οδυσσευς"), ("ΟΔΥΣΣΕΥΣ.", "οδυσσευς."), ("Σ", "σ"), ("ΑΣ ΑΣΑ", "ας ασα"),
    ("İ", "i\u{307}"),
  ])
  func lowercases(text: String, expected: String) throws {
    #expect(try transformed(text, "lowercase") == expected)
  }

  /// `text-transform-capitalize-026.html`, `-031.html`, `-035.html`, and `-036.html`.
  @Test(arguments: [
    ("HELLO Transformed world", "HELLO Transformed World"),
    (#"({[-–"«'.<?!transform"#, #"({[-–"«'.<?!Transform"#),
    ("in·hèrn", "In·hèrn"), ("don't stop", "Don't Stop"), ("foo_bar", "Foo_bar"),
    ("well-known", "Well-Known"), ("1st", "1st"), ("ⓐⓐ", "ⓐⓐ"), ("ǆ", "ǅ"),
  ])
  func capitalizes(text: String, expected: String) throws {
    #expect(try transformed(text, "capitalize") == expected)
  }

  /// `text-transform-capitalize-033.html` and `-036.html`: a word goes on past the end of its
  /// text node, whether or not that is transformed, but not past other content.
  @Test func capitalizesAWordOnceAcrossTextNodes() {
    let capitalize = TextTransform(letterCase: .capitalize)
    var transforming = TextTransforming()

    #expect(transforming.apply(.none, to: sourced("one t")).text == "one t")
    #expect(transforming.apply(capitalize, to: sourced("wo")).text == "wo")
    #expect(transforming.apply(capitalize, to: sourced(" three")).text == " Three")
    transforming.passContent()
    #expect(transforming.apply(capitalize, to: sourced("four")).text == "Four")
  }

  /// `text-transform-multiple-001.html`, `text-transform-fullwidth-001.xht` to `-004.xht`.
  @Test(arguments: [
    (["capitalize", "full-width"], "HELLO world", "ＨＥＬＬＯ　Ｗｏｒｌｄ"),
    (["uppercase", "full-width"], "ß", "ＳＳ"),
    (["full-width"], "~¢£¥¦¬¯₩｡ｶﾞﾡￂￜ￨￬￮", "～￠￡￥￤￢￣￦。カ\u{3099}ㄱㅏㅣ│↓○"),
    (["full-size-kana"], "ぁゎァヮㇰㇿｧｯ\u{1B132}\u{1B167}", "あわアワクロｱﾂこン"),
    (["full-width", "full-size-kana"], "ｧ", "ア"),
  ])
  func combines(keywords: [String], text: String, expected: String) throws {
    var transforming = TextTransforming()
    let transform = try #require(TextTransform(keywords: keywords))

    #expect(transforming.apply(transform, to: sourced(text)).text == expected)
  }

  /// Each letter a character becomes still comes from that character.
  @Test func keepsWhereTextCameFrom() {
    var transforming = TextTransforming()

    let result = transforming.apply(TextTransform(letterCase: .uppercase), to: sourced("aß𐐨b"))

    #expect(result.text == "ASS𐐀B")
    #expect(result.boundaries == [0, 1, 1, 2, 3, 4, 5])
  }
}
