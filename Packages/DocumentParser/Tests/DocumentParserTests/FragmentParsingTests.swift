import DOM
import DocumentParser
import Testing

@Suite struct FragmentParsingTests {
  static func element(_ name: String, in tree: DocumentTree, of document: NodeID) -> NodeID? {
    tree.dom.elements(withTagName: name, in: document).first
  }

  @Test func replacesTheChildrenOfTheContextElement() throws {
    var tree = DocumentTree()
    let document = tree.parseDocument("<div>old</div>")
    let division = try #require(Self.element("div", in: tree, of: document))

    tree.parseFragment("<b>new</b> text", into: division)

    #expect(
      tree.html5libFormat(of: division) == """
        | <b>
        |   "new"
        | " text"
        """
    )
    let children = tree.dom.children(of: division)
    #expect(children.allSatisfy { tree.dom.nodeDocument(of: $0) == document })
  }

  @Test func parsesInTheContextOfATable() throws {
    var tree = DocumentTree()
    let document = tree.parseDocument("<table></table>")
    let table = try #require(Self.element("table", in: tree, of: document))

    tree.parseFragment("<tr><td>x", into: table)

    #expect(tree.html5libFormat(of: table).hasPrefix("| <tbody>\n|   <tr>"))
  }

  @Test func parsesIntoTheTemplateContentsOfATemplate() throws {
    var tree = DocumentTree()
    let document = tree.parseDocument("<template></template>")
    let template = try #require(Self.element("template", in: tree, of: document))

    tree.parseFragment("<td>x", into: template)

    let contents = try #require(tree.templateContents(of: template))
    #expect(tree.html5libFormat(of: contents) == "| <td>\n|   \"x\"")
    #expect(!tree.dom.hasChildren(template))
  }

  @Test func ignoresAFormInsideAForm() throws {
    var tree = DocumentTree()
    let document = tree.parseDocument("<form><div></div></form>")
    let division = try #require(Self.element("div", in: tree, of: document))

    tree.parseFragment("<form><input>", into: division)

    #expect(tree.html5libFormat(of: division) == "| <input>")
  }

  @Test func parsesInTheContextOfAForeignElement() throws {
    var tree = DocumentTree()
    let document = tree.parseDocument("<svg></svg>")
    let svg = try #require(Self.element("svg", in: tree, of: document))

    tree.parseFragment("<circle/>", into: svg)

    #expect(tree.html5libFormat(of: svg) == "| <svg circle>")
  }

  @Test func updatesSelectedContentWhenOptionsAreSetIntoASelect() throws {
    var tree = DocumentTree()
    let html = "<select><button><selectedcontent></button><optgroup></optgroup></select>"
    let document = tree.parseDocument(html)
    let group = try #require(Self.element("optgroup", in: tree, of: document))

    tree.parseFragment("<option>Y", into: group)

    let selectedContent = try #require(Self.element("selectedcontent", in: tree, of: document))
    #expect(tree.dom.textContent(of: selectedContent) == "Y")
  }
}
