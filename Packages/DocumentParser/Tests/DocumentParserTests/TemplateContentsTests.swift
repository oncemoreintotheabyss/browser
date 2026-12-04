import DOM
import DocumentParser
import Testing

@Suite struct TemplateContentsTests {
  @Test func parsesTheTemplateContentsIntoADocumentFragment() throws {
    var tree = DocumentTree()
    let document = tree.parseDocument("<template><p>x</p></template>")

    let template = try #require(tree.dom.elements(withTagName: "template", in: document).first)
    let contents = try #require(tree.templateContents(of: template))
    #expect(tree.dom.kind(of: contents) == .documentFragment)
    #expect(!tree.dom.hasChildren(template))
    #expect(tree.dom.textContent(of: contents) == "x")
    #expect(tree.dom.nodeDocument(of: contents) == document)
  }

  @Test func writesTheContentsUnderAContentLine() {
    var tree = DocumentTree()
    let document = tree.parseDocument("<template>a</template>")

    #expect(
      tree.html5libFormat(of: document) == """
        | <html>
        |   <head>
        |     <template>
        |       content
        |         "a"
        |   <body>
        """
    )
  }

  @Test func otherElementsHaveNoContents() throws {
    var tree = DocumentTree()
    let document = tree.parseDocument("<p>")

    let paragraph = try #require(tree.dom.elements(withTagName: "p", in: document).first)
    #expect(tree.templateContents(of: paragraph) == nil)
  }
}
