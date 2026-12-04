import DOM
import DocumentParser
import Testing

@Suite struct HTMLSerializationTests {
  static func serializeDocument(_ html: String, isScriptingEnabled: Bool = false) -> String {
    var tree = DocumentTree()
    let document = tree.parseDocument(html, isScriptingEnabled: isScriptingEnabled)
    return tree.serializeHTMLFragment(of: document, isScriptingEnabled: isScriptingEnabled)
  }

  static func serializeBody(_ html: String) -> String {
    var tree = DocumentTree()
    let document = tree.parseDocument(html)
    guard let body = tree.dom.elements(withTagName: "body", in: document).first else { return "" }
    return tree.serializeHTMLFragment(of: body)
  }

  @Test func serializesADocument() {
    let html = "<!DOCTYPE html><title>T</title><p class=a>Hi<!--c--><?pi data?>"

    #expect(
      Self.serializeDocument(html)
        == "<!DOCTYPE html><html><head><title>T</title></head>"
        + "<body><p class=\"a\">Hi<!--c--><?pi data?></p></body></html>"
    )
  }

  @Test func writesNoEndTagForVoidElements() {
    #expect(Self.serializeBody("<br><img src=x><p>") == "<br><img src=\"x\"><p></p>")
  }

  @Test func serializesNothingInsideAVoidElement() {
    var tree = DocumentTree()
    let document = tree.parseDocument("<br>")
    let lineBreak = tree.dom.elements(withTagName: "br", in: document)[0]

    #expect(tree.serializeHTMLFragment(of: lineBreak) == "")
  }

  @Test func escapesText() {
    #expect(
      Self.serializeBody("a &amp; b &lt; c &gt; d&nbsp;\"") == "a &amp; b &lt; c &gt; d&nbsp;\"")
  }

  @Test func escapesAttributeValues() {
    let html = "<p title='&amp; &lt; &gt; &nbsp; \"'>"

    #expect(Self.serializeBody(html) == "<p title=\"&amp; &lt; &gt; &nbsp; &quot;\"></p>")
  }

  @Test func writesRawTextElementsLiterally() {
    let html = "<script>a < b && c</script><style>p > a {}</style><xmp><b></xmp>"

    #expect(Self.serializeBody(html).contains("<xmp><b></xmp>"))
    #expect(Self.serializeDocument(html).contains("<script>a < b && c</script>"))
    #expect(Self.serializeDocument(html).contains("<style>p > a {}</style>"))
  }

  @Test func writesNoscriptTextLiterallyOnlyWithScripting() {
    let html = "<body><noscript><p>x</p></noscript>"

    #expect(Self.serializeDocument(html).contains("<noscript><p>x</p></noscript>"))
    #expect(
      Self.serializeDocument(html, isScriptingEnabled: true)
        .contains("<noscript><p>x</p></noscript>")
    )
  }

  @Test func serializesTemplateContents() {
    #expect(
      Self.serializeDocument("<template><p>x</template>").contains("<template><p>x</p></template>"))
  }

  @Test func serializesTheContentsOfATemplateItself() throws {
    var tree = DocumentTree()
    let document = tree.parseDocument("<template><p>x</template>")
    let template = try #require(tree.dom.elements(withTagName: "template", in: document).first)

    #expect(tree.serializeHTMLFragment(of: template) == "<p>x</p>")
  }

  @Test func serializesForeignElementsAndAttributes() {
    let html = "<svg viewbox='0 0 1 1' xmlns:xlink='http://www.w3.org/1999/xlink'><a xlink:href=x>"

    #expect(
      Self.serializeBody(html)
        == "<svg viewBox=\"0 0 1 1\" xmlns:xlink=\"http://www.w3.org/1999/xlink\">"
        + "<a xlink:href=\"x\"></a></svg>"
    )
  }

  @Test func serializesDeepNestingWithoutRecursion() {
    let html = String(repeating: "<span>", count: 5_000)

    let serialized = Self.serializeBody(html)
    #expect(serialized.hasPrefix("<span><span>"))
    #expect(serialized.hasSuffix("</span></span>"))
  }
}
