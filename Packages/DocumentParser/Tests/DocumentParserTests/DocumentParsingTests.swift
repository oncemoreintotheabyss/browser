import DOM
import DocumentParser
import Infra
import Testing

@Suite struct DocumentParsingTests {
  @Test func buildsTheDocumentTree() {
    var tree = DocumentTree()
    let document = tree.parseDocument("<!DOCTYPE html><title>T</title><p class=a>Hi<!--c-->")

    #expect(
      tree.html5libFormat(of: document) == """
        | <!DOCTYPE html>
        | <html>
        |   <head>
        |     <title>
        |       "T"
        |   <body>
        |     <p>
        |       class="a"
        |       "Hi"
        |       <!-- c -->
        """
    )
  }

  @Test func theDocumentIsAnHTMLDocumentInNoQuirksModeWithADoctype() {
    var tree = DocumentTree()
    let document = tree.parseDocument("<!DOCTYPE html>")

    #expect(tree.dom.isHTMLDocument(document))
    #expect(tree.dom.mode(of: document) == .noQuirks)
  }

  @Test func setsQuirksModeWithoutADoctype() {
    var tree = DocumentTree()
    let document = tree.parseDocument("<p>")

    #expect(tree.dom.mode(of: document) == .quirks)
  }

  @Test func everyNodeBelongsToTheDocument() {
    var tree = DocumentTree()
    let document = tree.parseDocument("<p>a<b>b</b>")

    let nodes = tree.dom.descendants(of: document)
    #expect(nodes.count == 7)
    #expect(nodes.allSatisfy { tree.dom.nodeDocument(of: $0) == document })
  }

  @Test func mergesTextThatTheAdoptionAgencyMovesNextToText() {
    var tree = DocumentTree()
    let document = tree.parseDocument("<p>1<b>2</p>3")

    let format = tree.html5libFormat(of: document)
    #expect(format.hasSuffix("|       \"3\""))
  }

  @Test func namespacesForeignElementsAndAttributes() {
    var tree = DocumentTree()
    let document = tree.parseDocument("<svg viewbox='0 0 1 1'><a xlink:href=x></a></svg>")

    let svg = tree.dom.elements(withTagName: "svg", in: document)[0]
    #expect(tree.dom.namespaceURI(of: svg) == .svgNamespace)
    #expect(tree.dom.attribute(localName: "viewBox", namespace: nil, of: svg) == "0 0 1 1")
    let link = tree.dom.children(of: svg)[0]
    #expect(tree.dom.attribute(localName: "href", namespace: .xlinkNamespace, of: link) == "x")
  }

  @Test func parsesNoscriptByTheScriptingFlag() {
    var scripting = DocumentTree()
    let withScripting = scripting.parseDocument("<noscript><p>", isScriptingEnabled: true)
    var noScripting = DocumentTree()
    let withoutScripting = noScripting.parseDocument("<noscript><p>", isScriptingEnabled: false)

    #expect(scripting.html5libFormat(of: withScripting).contains("\"<p>\""))
    #expect(noScripting.html5libFormat(of: withoutScripting).contains("<p>"))
    #expect(!noScripting.html5libFormat(of: withoutScripting).contains("\"<p>\""))
  }

  @Test func parsesTwoDocumentsIntoOneTree() {
    var tree = DocumentTree()
    let first = tree.parseDocument("<p>one")
    let second = tree.parseDocument("<p>two")

    #expect(first != second)
    #expect(tree.dom.textContent(of: tree.dom.children(of: first)[0]) == "one")
    #expect(tree.dom.textContent(of: tree.dom.children(of: second)[0]) == "two")
  }
}
