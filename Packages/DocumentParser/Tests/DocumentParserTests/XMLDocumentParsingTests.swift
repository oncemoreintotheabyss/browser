import DOM
import DocumentParser
import Foundation
import Infra
import Testing
import XMLSyntax

/// Records the scripts an XML parse pauses at.
private struct RecordedScripts: ScriptElementHandling {
  var texts: [String] = []
  var startLines: [Int?] = []

  mutating func runScript(_ script: NodeID, startLine: Int?, in tree: inout DocumentTree) {
    texts.append(tree.dom.textContent(of: script) ?? "")
    startLines.append(startLine)
  }
}

@Suite struct XMLDocumentParsingTests {
  static func text(_ path: String) -> String {
    Fixture.text(path)
  }

  static func documentElement(of document: NodeID, in tree: DocumentTree) -> NodeID? {
    tree.dom.children(of: document).first { tree.dom.kind(of: $0) == .element }
  }

  @Test func buildsAnXMLDocument() throws {
    var tree = DocumentTree()
    let parsed = tree.parseXMLDocument(
      Self.text("XML/page.xhtml"), contentType: "application/xhtml+xml")
    let document = parsed.document
    #expect(parsed.error == nil)
    #expect(!tree.dom.isHTMLDocument(document))
    #expect(tree.dom.contentType(of: document) == "application/xhtml+xml")
    let kinds = tree.dom.children(of: document).map { tree.dom.kind(of: $0) }
    #expect(kinds == [.processingInstruction, .documentType, .comment, .element])

    let html = try #require(Self.documentElement(of: document, in: tree))
    #expect(tree.dom.namespaceURI(of: html) == .htmlNamespace)
    #expect(
      tree.dom.attributes(of: html).map(\.qualifiedName) == ["xmlns", "xmlns:svg", "xml:lang"])

    let descendants = tree.dom.descendants(of: html)
    let paragraph = try #require(descendants.first { tree.dom.localName(of: $0) == "p" })
    let paragraphKinds = tree.dom.children(of: paragraph).map { tree.dom.kind(of: $0) }
    #expect(paragraphKinds == [.text, .cdataSection, .text])
    #expect(tree.dom.textContent(of: paragraph) == "one <two> three")

    let svg = try #require(descendants.first { tree.dom.localName(of: $0) == "svg" })
    #expect(tree.dom.namespaceURI(of: svg) == .svgNamespace)
    #expect(tree.dom.prefix(of: svg) == "svg")
  }

  @Test func pausesAtScriptsWithTheirStartLines() {
    var tree = DocumentTree()
    var scripts = RecordedScripts()
    _ = tree.parseXMLDocument(Self.text("XML/page.xhtml"), scripts: &scripts)
    #expect(scripts.texts == ["run()"])
    #expect(scripts.startLines == [6])
  }

  @Test func keepsWhatWasBuiltBeforeAnErrorAndReportsIt() throws {
    var tree = DocumentTree()
    let parsed = tree.parseXMLDocument(Self.text("XML/mismatched-end-tag.xhtml"))
    #expect(parsed.error?.code == .mismatchedEndTag)
    let html = try #require(Self.documentElement(of: parsed.document, in: tree))
    #expect(tree.dom.textContent(of: html) == "kept")
  }

  @Test func anXHTMLDocumentHasHTMLsNamedCharacterReferences() throws {
    var tree = DocumentTree()
    let parsed = tree.parseXMLDocument(Self.text("XML/named-references.xhtml"))
    #expect(parsed.error == nil)
    let html = try #require(Self.documentElement(of: parsed.document, in: tree))
    #expect(tree.dom.textContent(of: html) == "café\u{A0}&A")
  }
}
