import Infra
import Testing

@testable import DOM

// Ported from web-platform-tests at 81d7e265a21b36ca4e752e6359d2024d8fffba78,
// html/semantics/scripting-1/the-template-element/. Each test names the file it
// came from and carries the upstream test's name.
@Suite struct TemplateContentsTests {
  var tree = DOMTree()
  let fixture: HTMLDocumentFixture
  var document: NodeID { fixture.document }

  init() throws {
    fixture = try HTMLDocumentFixture(in: &tree)
  }

  /// A `template` holding `div#div1` and `div#div2`, as the cloning tests'
  /// `innerHTML` makes it.
  mutating func templateWithTwoDivs() throws -> NodeID {
    let template = try tree.createElement("template", in: document)
    let contents = try #require(tree.templateContents(of: template))
    for id in ["div1", "div2"] {
      let div = try tree.createElement("div", in: document)
      try tree.setAttribute("id", id, on: div)
      try tree.append(div, to: contents)
    }
    try tree.append(template, to: fixture.body)
    return template
  }

  @Test mutating func everyHTMLTemplateHasContents() throws {
    let template = try tree.createElement("template", in: document)
    let contents = try #require(tree.templateContents(of: template))
    #expect(tree.kind(of: contents) == .documentFragment)
    #expect(tree.host(of: contents) == template)
    #expect(!tree.hasChildren(template))
  }

  @Test mutating func otherElementsHaveNoContents() throws {
    let div = try tree.createElement("div", in: document)
    let svgTemplate = try tree.createElement(
      qualifiedName: "template",
      namespace: String.svgNamespace,
      in: document
    )
    #expect(tree.templateContents(of: div) == nil)
    #expect(tree.templateContents(of: svgTemplate) == nil)
    #expect(tree.templateContents(of: document) == nil)
    let fragment = tree.createDocumentFragment(in: document)
    #expect(tree.host(of: fragment) == nil)
  }

  // definitions/template-contents-owner-test-002.html, "The template contents
  // owner document must be different from template owner document"
  // definitions/template-contents-owner-document-type.html, "The template
  // contents owner document type is HTML document"
  @Test mutating func contentsBelongToAnotherHTMLDocument() throws {
    let template = try tree.createElement("template", in: document)
    let contents = try #require(tree.templateContents(of: template))
    let owner = tree.nodeDocument(of: contents)
    #expect(owner != document)
    #expect(tree.kind(of: owner) == .document)
    #expect(tree.isHTMLDocument(owner))
    let div = try tree.createElement("DIV", in: owner)
    #expect(tree.localName(of: div) == "div")
  }

  @Test mutating func contentsOfAnXMLDocumentsTemplateBelongToAnXMLDocument() throws {
    let xml = tree.createDocument(language: .xml)
    let template = try tree.createElement(
      qualifiedName: "template",
      namespace: String.htmlNamespace,
      in: xml
    )
    let contents = try #require(tree.templateContents(of: template))
    let owner = tree.nodeDocument(of: contents)
    #expect(owner != xml)
    #expect(!tree.isHTMLDocument(owner))
  }

  // template-element/template-content-node-document.html, "Node document of
  // the template content attribute must be template contents owner. Nested
  // template element created by createElement" and "Load HTML file with
  // multiple template elements"
  @Test mutating func templatesOfADocumentShareOneOwner() throws {
    let template = try tree.createElement("template", in: document)
    let nested = try tree.createElement("template", in: document)
    try tree.append(nested, to: template)
    let other = try tree.createElement("template", in: document)
    let owner = try tree.nodeDocument(of: #require(tree.templateContents(of: template)))
    #expect(try tree.nodeDocument(of: #require(tree.templateContents(of: nested))) == owner)
    #expect(try tree.nodeDocument(of: #require(tree.templateContents(of: other))) == owner)
  }

  // template-element/template-content-node-document.html, "Nested template
  // element created by innerHTML": a template made in the owner document uses
  // that document itself.
  @Test mutating func theOwnerDocumentOwnsItsOwnTemplatesContents() throws {
    let template = try tree.createElement("template", in: document)
    let owner = try tree.nodeDocument(of: #require(tree.templateContents(of: template)))
    let nested = try tree.createElement("template", in: owner)
    #expect(try tree.nodeDocument(of: #require(tree.templateContents(of: nested))) == owner)
  }

  // template-element/template-content-hierarcy.html, "Template content should
  // throw when its ancestor is being appended."
  @Test mutating func insertingAHostIntoItsContentsThrows() throws {
    let parent = try tree.createElement("div", in: document)
    let template = try tree.createElement("template", in: document)
    try tree.append(template, to: parent)
    try tree.append(parent, to: fixture.body)
    let contents = try #require(tree.templateContents(of: template))
    let span = try tree.createElement("span", in: document)
    try tree.append(span, to: contents)
    #expect(throws: DOMError.hierarchyRequest) { try tree.append(parent, to: contents) }
    #expect(throws: DOMError.hierarchyRequest) { try tree.append(template, to: contents) }
    #expect(throws: DOMError.hierarchyRequest) { try tree.append(parent, to: span) }
    #expect(throws: DOMError.hierarchyRequest) { try tree.append(template, to: span) }
  }

  // template-element/template-content-hierarcy.html, "Template content should
  // throw exception when its ancestor in a different document but connected
  // via host is being append."
  @Test mutating func adoptingTheContentsKeepsTheHost() throws {
    let parent = try tree.createElement("div", in: document)
    let template = try tree.createElement("template", in: document)
    try tree.append(template, to: parent)
    let contents = try #require(tree.templateContents(of: template))
    let span = try tree.append(try tree.createElement("span", in: document), to: contents)
    let newDocument = try HTMLDocumentFixture(in: &tree)
    #expect(try tree.adopt(contents, into: newDocument.document) == contents)
    #expect(tree.nodeDocument(of: template) == document)
    #expect(tree.nodeDocument(of: contents) == newDocument.document)
    #expect(tree.templateContents(of: template) == contents)
    #expect(throws: DOMError.hierarchyRequest) { try tree.append(parent, to: contents) }
    #expect(throws: DOMError.hierarchyRequest) { try tree.append(template, to: span) }
    #expect(tree.firstChild(of: contents) == span)
    try tree.append(contents, to: newDocument.body)
    #expect(tree.firstChild(of: contents) == nil)
    #expect(tree.templateContents(of: template) == contents)
  }

  // template-element/template-content-hierarcy.html, "Template content should
  // throw when an ancestor across two template boundaries is being appended."
  @Test mutating func hostsAreFollowedAcrossTwoBoundaries() throws {
    let outer = try tree.createElement("template", in: document)
    let inner = try tree.createElement("template", in: document)
    let div = try tree.createElement("div", in: document)
    let span = try tree.createElement("span", in: document)
    let outerContents = try #require(tree.templateContents(of: outer))
    try tree.append(inner, to: outerContents)
    let innerContents = try #require(tree.templateContents(of: inner))
    try tree.append(div, to: innerContents)
    try tree.append(span, to: div)
    #expect(throws: DOMError.hierarchyRequest) { try tree.append(outer, to: innerContents) }
    #expect(throws: DOMError.hierarchyRequest) { try tree.append(outer, to: span) }
    #expect(throws: DOMError.hierarchyRequest) { try tree.append(inner, to: span) }
    let paragraph = try tree.createElement("p", in: document)
    try tree.append(paragraph, to: innerContents)
    #expect(tree.lastChild(of: innerContents) == paragraph)
  }

  // template-element/node-document-changes.html, "Changing of template
  // element's node document. Test that ownerDocument of a not empty template
  // and its content changes" and the nested template case
  @Test mutating func adoptingATemplateAdoptsItsContents() throws {
    let template = try tree.createElement("template", in: document)
    let contents = try #require(tree.templateContents(of: template))
    let nested = try tree.createElement("template", in: document)
    let div = try tree.createElement("div", in: document)
    try tree.append(div, to: contents)
    try tree.append(nested, to: contents)
    let nestedContents = try #require(tree.templateContents(of: nested))
    let other = try HTMLDocumentFixture(in: &tree)
    let otherTemplate = try tree.createElement("template", in: other.document)
    let otherOwner = try tree.nodeDocument(of: #require(tree.templateContents(of: otherTemplate)))
    try tree.append(template, to: other.body)
    #expect(tree.nodeDocument(of: template) == other.document)
    #expect(tree.nodeDocument(of: contents) == otherOwner)
    #expect(tree.nodeDocument(of: div) == otherOwner)
    #expect(tree.nodeDocument(of: nested) == otherOwner)
    #expect(tree.nodeDocument(of: nestedContents) == otherOwner)
  }

  // additions-to-the-steps-to-clone-a-node/template-clone-children.html,
  // "Clone template node. Test call to cloneNode(true)"
  // additions-to-the-steps-to-clone-a-node/templates-copy-document-owner.html,
  // "ownerDocument of cloned template content is set to template content
  // owner. Test cloning with children"
  @Test mutating func cloningASubtreeCopiesTheContents() throws {
    let template = try templateWithTwoDivs()
    let copy = tree.clone(template, subtree: true)
    let contents = try #require(tree.templateContents(of: template))
    let copyContents = try #require(tree.templateContents(of: copy))
    #expect(copyContents != contents)
    #expect(tree.children(of: copyContents).count == 2)
    #expect(tree.element(withID: "div1", in: copyContents) != nil)
    #expect(tree.element(withID: "div2", in: copyContents) != nil)
    let owner = tree.nodeDocument(of: contents)
    #expect(tree.nodeDocument(of: copyContents) == owner)
    #expect(tree.descendants(of: copyContents).allSatisfy { tree.nodeDocument(of: $0) == owner })
  }

  // additions-to-the-steps-to-clone-a-node/template-clone-children.html,
  // "Clone template node. Test call to cloneNode(false)"
  @Test mutating func cloningOneNodeGivesEmptyContents() throws {
    let template = try templateWithTwoDivs()
    let copy = tree.clone(template)
    let copyContents = try #require(tree.templateContents(of: copy))
    #expect(!tree.hasChildren(copyContents))
    let contents = try #require(tree.templateContents(of: template))
    #expect(tree.nodeDocument(of: copyContents) == tree.nodeDocument(of: contents))
  }

  // additions-to-the-steps-to-clone-a-node/templates-copy-document-owner.html,
  // "ownerDocument of cloned template content is set to template content
  // owner. Test cloning nested template"
  @Test mutating func cloningCopiesNestedContents() throws {
    let template = try templateWithTwoDivs()
    let contents = try #require(tree.templateContents(of: template))
    let nested = try tree.createElement("template", in: document)
    try tree.append(nested, to: contents)
    let nestedContents = try #require(tree.templateContents(of: nested))
    try tree.append(tree.createTextNode("inner", in: document), to: nestedContents)
    let copy = tree.clone(template, subtree: true)
    let copyContents = try #require(tree.templateContents(of: copy))
    let nestedCopy = try #require(tree.lastChild(of: copyContents))
    let nestedCopyContents = try #require(tree.templateContents(of: nestedCopy))
    #expect(nestedCopyContents != nestedContents)
    #expect(tree.textContent(of: nestedCopyContents) == "inner")
    #expect(tree.nodeDocument(of: nestedCopyContents) == tree.nodeDocument(of: contents))
  }

  @Test mutating func importingATemplateCopiesItsContentsIntoTheNewOwner() throws {
    let template = try templateWithTwoDivs()
    let other = tree.createDocument(language: .html)
    let copy = try tree.importNode(template, into: other, subtree: true)
    let copyContents = try #require(tree.templateContents(of: copy))
    let otherOwner = tree.nodeDocument(of: copyContents)
    #expect(otherOwner != other)
    #expect(otherOwner != tree.nodeDocument(of: try #require(tree.templateContents(of: template))))
    #expect(tree.children(of: copyContents).count == 2)
  }
}
