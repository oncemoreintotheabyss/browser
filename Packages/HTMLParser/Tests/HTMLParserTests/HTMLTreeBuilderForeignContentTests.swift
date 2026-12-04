import HTMLParser
import Testing

/// SVG and MathML inside HTML, and fragment parsing.
@Suite struct HTMLTreeBuilderForeignContentTests {
  static func descriptions(from builder: consuming HTMLTreeBuilder) -> [HTMLElementDescription] {
    HTMLTreeBuilderTests.events(from: builder).compactMap { event in
      if case .createElement(_, let description) = event { description } else { nil }
    }
  }

  static func serialize(_ builder: consuming HTMLTreeBuilder) throws -> String {
    try HTML5LibTreeSerializer.serialize(TreeRecorder.record(builder).root)
  }

  @Test func adjustsSVGNamesAndNamespacedAttributes() {
    let markup = "<svg viewbox=1><foreignobject xlink:href=a xml:lang=en xmlns:xlink=b>"
    let descriptions = Self.descriptions(from: HTMLTreeBuilder(markup))

    let svg = descriptions.first { $0.localName == "svg" }
    #expect(svg?.namespace == .svg)
    #expect(svg?.attributes == [HTMLTreeAttribute(localName: "viewBox", value: "1")])
    let foreignObject = descriptions.first { $0.localName == "foreignObject" }
    #expect(foreignObject?.namespace == .svg)
    #expect(
      foreignObject?.attributes == [
        HTMLTreeAttribute(namespace: .xlink, prefix: "xlink", localName: "href", value: "a"),
        HTMLTreeAttribute(namespace: .xml, prefix: "xml", localName: "lang", value: "en"),
        HTMLTreeAttribute(namespace: .xmlns, prefix: "xmlns", localName: "xlink", value: "b"),
      ])
  }

  @Test func adjustsTheMathMLDefinitionURLAttribute() {
    let descriptions = Self.descriptions(from: HTMLTreeBuilder("<math definitionurl=a>"))

    let math = descriptions.first { $0.localName == "math" }
    #expect(math?.namespace == .mathML)
    #expect(math?.attributes == [HTMLTreeAttribute(localName: "definitionURL", value: "a")])
  }

  @Test func allowsCDATASectionsOnlyInForeignContent() throws {
    let tree = try Self.serialize(HTMLTreeBuilder("<p><![CDATA[a]]><svg><![CDATA[b]]>"))

    #expect(tree.contains("<!-- [CDATA[a]] -->"))
    #expect(tree.contains("|         \"b\""))
  }

  @Test func leavesForeignContentAtAnHTMLStartTag() {
    let descriptions = Self.descriptions(from: HTMLTreeBuilder("<svg><circle><p>"))

    #expect(descriptions.first { $0.localName == "circle" }?.namespace == .svg)
    #expect(descriptions.first { $0.localName == "p" }?.namespace == .html)
  }

  @Test func runsASelfClosingSVGScript() {
    let events = HTMLTreeBuilderTests.events(from: HTMLTreeBuilder("<svg><script/>"))

    // html 1, head 2, body 3, svg 4, script 5.
    #expect(events.contains(.runScript(HTMLNodeID(rawValue: 5))))
  }

  @Test func parsesAFragmentUnderTheFragmentRoot() {
    let builder = HTMLTreeBuilder(fragment: "a<b>c", context: HTMLFragmentContext(localName: "div"))
    let events = HTMLTreeBuilderTests.events(from: builder)

    let first = HTMLNodeID(rawValue: 1)
    let expected: [HTMLTreeEvent] = [
      .insertText("a", into: HTMLInsertionPoint(parent: .document)),
      .createElement(
        first,
        HTMLElementDescription(localName: "b", position: HTMLSourcePosition(line: 1, column: 2))
      ),
      .insert(first, into: HTMLInsertionPoint(parent: .document)),
      .insertText("c", into: HTMLInsertionPoint(parent: first)),
      .closeElement(first),
      .finish,
    ]
    #expect(events == expected)
  }

  @Test func startsAFragmentInTheContextElementsMode() throws {
    let row = HTMLFragmentContext(localName: "tr")
    let title = HTMLFragmentContext(localName: "title")
    let path = HTMLFragmentContext(namespace: .svg, localName: "path")

    #expect(
      try Self.serialize(HTMLTreeBuilder(fragment: "<td>a", context: row)) == "| <td>\n|   \"a\"")
    #expect(
      try Self.serialize(HTMLTreeBuilder(fragment: "<b>&amp;", context: title)) == "| \"<b>&\"")
    #expect(try Self.serialize(HTMLTreeBuilder(fragment: "<a>", context: path)) == "| <svg a>")
  }

  @Test func ignoresAFormInAFragmentInsideAForm() throws {
    let inside = HTMLFragmentContext(localName: "div", hasFormAncestor: true)
    let outside = HTMLFragmentContext(localName: "div")

    #expect(try Self.serialize(HTMLTreeBuilder(fragment: "<form>a", context: inside)) == "| \"a\"")
    let tree = try Self.serialize(HTMLTreeBuilder(fragment: "<form>a", context: outside))
    #expect(tree == "| <form>\n|   \"a\"")
  }

  @Test func keepsAParagraphOpenAtATableInAQuirksModeFragment() throws {
    let quirks = HTMLFragmentContext(localName: "div", documentMode: .quirks)

    let tree = try Self.serialize(HTMLTreeBuilder(fragment: "<p><table>", context: quirks))
    #expect(tree == "| <p>\n|   <table>")
  }
}
