import DOM
import DocumentParser
import Foundation
import Testing

@MainActor
@Suite struct PageComputedStyleTests {
  @Test func anInlineStyleAppliesOnlyWhereThePolicyAllowsIt() throws {
    let html = try String(
      contentsOf: Suite.fixture("content-security-policy/inline-styles.html"), encoding: .utf8)
    var tree = DocumentTree()
    let document = tree.parseDocument(html)
    let paragraph = try #require(tree.dom.elements(withTagName: "p", in: document).first)
    let style = PageComputedStyle(servedHeaders: [])
    let value = { (property: String) in
      style.propertyValue(property, of: paragraph, pseudoElement: nil, in: tree)
    }

    #expect(value("margin-top") == "1px")
    #expect(value("margin-left") == "1px")
    #expect(value("margin-right") == "1px")
  }

  @Test func aFlowRelativePropertyHasAValueAndAnUnknownOneNone() throws {
    let html = try String(
      contentsOf: Suite.fixture("content-security-policy/inline-styles.html"), encoding: .utf8)
    var tree = DocumentTree()
    let document = tree.parseDocument(html)
    let paragraph = try #require(tree.dom.elements(withTagName: "p", in: document).first)
    let style = PageComputedStyle(servedHeaders: [])

    #expect(
      style.propertyValue("margin-inline", of: paragraph, pseudoElement: nil, in: tree) == "1px")
    #expect(style.propertyValue("nonsense", of: paragraph, pseudoElement: nil, in: tree).isEmpty)
  }
}
