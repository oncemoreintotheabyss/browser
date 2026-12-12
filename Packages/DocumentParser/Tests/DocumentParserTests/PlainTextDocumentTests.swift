import DOM
import DocumentParser
import Testing

@Suite struct PlainTextDocumentTests {
  @Test func putsTheTextInAPreElement() {
    var tree = DocumentTree()
    let document = tree.parsePlainTextDocument("a <b>&amp;\n</pre>")

    #expect(
      tree.html5libFormat(of: document) == """
        | <html>
        |   <head>
        |   <body>
        |     <pre>
        |       "a <b>&amp;
        </pre>"
        """
    )
  }

  @Test func makesAnHTMLDocument() {
    var tree = DocumentTree()
    let document = tree.parsePlainTextDocument("text")

    #expect(tree.dom.isHTMLDocument(document))
  }
}
