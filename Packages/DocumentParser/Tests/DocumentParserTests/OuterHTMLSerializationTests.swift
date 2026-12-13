import DOM
import DocumentParser
import Testing

@Suite struct OuterHTMLSerializationTests {
  private static func outerHTML(ofFirst tagName: String, in html: String) throws -> String {
    var tree = DocumentTree()
    let document = tree.parseDocument(html)
    let element = try #require(tree.dom.elements(withTagName: tagName, in: document).first)
    return tree.serializeHTML(of: element)
  }

  @Test func serializesAnElementWithItsTagsAndChildren() throws {
    let html = "<div id=outer class='a b'>one<b>two</b><!--c--></div><p>after"

    #expect(
      try Self.outerHTML(ofFirst: "div", in: html)
        == "<div id=\"outer\" class=\"a b\">one<b>two</b><!--c--></div>")
  }

  @Test func serializesAVoidElementAsItsStartTag() throws {
    #expect(try Self.outerHTML(ofFirst: "img", in: "<img src=x alt>") == "<img src=\"x\" alt=\"\">")
  }

  @Test func serializesATemplateWithItsContents() throws {
    #expect(
      try Self.outerHTML(ofFirst: "template", in: "<template><p>x</template>")
        == "<template><p>x</p></template>")
  }

  @Test func writesTheTextOfAScriptLiterally() throws {
    #expect(
      try Self.outerHTML(ofFirst: "script", in: "<script>a < b && c</script>")
        == "<script>a < b && c</script>")
  }

  @Test func serializesADocumentAsItsChildren() {
    var tree = DocumentTree()
    let document = tree.parseDocument("<!DOCTYPE html><p>x")

    #expect(tree.serializeHTML(of: document) == tree.serializeHTMLFragment(of: document))
  }
}
