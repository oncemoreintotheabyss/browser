import DOM
import DocumentParser
import Testing

@Suite struct FormOwnerTests {
  static func parse(_ html: String) -> (tree: DocumentTree, document: NodeID) {
    var tree = DocumentTree()
    let document = tree.parseDocument(html)
    return (tree, document)
  }

  static func first(_ name: String, in parsed: (tree: DocumentTree, document: NodeID)) -> NodeID? {
    parsed.tree.dom.elements(withTagName: name, in: parsed.document).first
  }

  @Test func associatesAControlWithTheOpenForm() throws {
    let parsed = Self.parse("<form><input></form>")

    let form = try #require(Self.first("form", in: parsed))
    let input = try #require(Self.first("input", in: parsed))
    #expect(parsed.tree.formOwner(of: input) == form)
  }

  @Test func keepsTheFormAfterTheFormElementIsClosedByAnotherElement() throws {
    // The form element pointer stays set when `</form>` is ignored inside a `div`.
    let parsed = Self.parse("<div><form></div><button>")

    let form = try #require(Self.first("form", in: parsed))
    let button = try #require(Self.first("button", in: parsed))
    #expect(parsed.tree.formOwner(of: button) == form)
  }

  @Test func associatesAnImage() throws {
    let parsed = Self.parse("<form><img>")

    let image = try #require(Self.first("img", in: parsed))
    #expect(parsed.tree.formOwner(of: image) != nil)
  }

  @Test func doesNotAssociateAListedElementWithAFormAttribute() throws {
    let parsed = Self.parse("<form><input form=other>")

    let input = try #require(Self.first("input", in: parsed))
    #expect(parsed.tree.formOwner(of: input) == nil)
  }

  @Test func doesNotAssociateAnElementThatIsNotFormAssociated() throws {
    let parsed = Self.parse("<form><div>")

    let division = try #require(Self.first("div", in: parsed))
    #expect(parsed.tree.formOwner(of: division) == nil)
  }

  @Test func doesNotAssociateInsideATemplate() throws {
    let parsed = Self.parse("<form><template><input></template>")

    let template = try #require(Self.first("template", in: parsed))
    let contents = try #require(parsed.tree.templateContents(of: template))
    let input = try #require(parsed.tree.dom.children(of: contents).first)
    #expect(parsed.tree.formOwner(of: input) == nil)
  }
}
