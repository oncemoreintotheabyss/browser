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
    #expect(tree.dom.templateContents(of: template) == contents)
  }

  // Ported from web-platform-tests at 81d7e265a21b36ca4e752e6359d2024d8fffba78,
  // html/semantics/scripting-1/the-template-element/definitions/
  // template-contents-owner-test-002.html, "The template contents owner document must be
  // different from template owner document, which has browsing context. Template element is
  // created by HTML parser", and template-element/template-content-node-document.html,
  // "Nested template element created by innerHTML".
  @Test func theContentsBelongToTheInertTemplateDocument() throws {
    var tree = DocumentTree()
    let document = tree.parseDocument("<template><div></div><template>x</template></template>")

    let templates = tree.dom.elements(withTagName: "template", in: document)
    let template = try #require(templates.first)
    let contents = try #require(tree.templateContents(of: template))
    let owner = tree.dom.nodeDocument(of: contents)
    #expect(owner != document)
    #expect(tree.dom.isHTMLDocument(owner))
    let descendants = tree.dom.descendants(of: contents)
    #expect(descendants.allSatisfy { tree.dom.nodeDocument(of: $0) == owner })
    let nested = try #require(tree.dom.elements(withTagName: "template", in: contents).first)
    let nestedContents = try #require(tree.templateContents(of: nested))
    #expect(tree.dom.nodeDocument(of: nestedContents) == owner)
    #expect(tree.dom.textContent(of: nestedContents) == "x")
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
