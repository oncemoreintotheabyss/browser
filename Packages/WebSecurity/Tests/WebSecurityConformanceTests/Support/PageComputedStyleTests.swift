import DOM
import DocumentParser
import Foundation
import Testing

@MainActor
@Suite struct PageComputedStyleTests {
  /// The fixture page's paragraph, and its computed style once its inline styles are checked
  /// as an engine checks them.
  private func checkedPage() throws -> (tree: DocumentTree, paragraph: NodeID, PageInlineStyles) {
    let html = try String(
      contentsOf: Suite.fixture("content-security-policy/inline-styles.html"), encoding: .utf8)
    var tree = DocumentTree()
    let document = tree.parseDocument(html)
    let checks = PageInlineStyles(servedHeaders: [])
    for sheet in tree.dom.elements(withTagName: "style", in: document) {
      _ = checks.styleElement(
        sheet, text: tree.dom.textContent(of: sheet) ?? "",
        nonce: tree.dom.attribute("nonce", of: sheet) ?? "", isParserInserted: true, in: tree.dom)
    }
    let paragraph = try #require(tree.dom.elements(withTagName: "p", in: document).first)
    let value = try #require(tree.dom.attribute("style", of: paragraph))
    _ = checks.styleAttribute(paragraph, value: value, isParserInserted: true, in: tree.dom)
    return (tree, paragraph, checks)
  }

  @Test func anInlineStyleAppliesOnlyWhereThePolicyAllowsIt() throws {
    let (tree, paragraph, checks) = try checkedPage()
    let style = PageComputedStyle(inlineStyles: checks)
    let value = { (property: String) in
      style.propertyValue(property, of: paragraph, pseudoElement: nil, in: tree)
    }

    #expect(value("margin-top") == "1px")
    #expect(value("margin-left") == "1px")
    #expect(value("margin-right") == "1px")
  }

  @Test func aStyleAttributeAScriptWroteAppliesWhateverThePolicySays() throws {
    let (tree, paragraph, checks) = try checkedPage()
    checks.styleAttributeApplies(paragraph, in: tree.dom)
    let style = PageComputedStyle(inlineStyles: checks)

    #expect(
      style.propertyValue("margin-right", of: paragraph, pseudoElement: nil, in: tree) == "2px")
  }

  @Test func aFlowRelativePropertyHasAValueAndAnUnknownOneNone() throws {
    let (tree, paragraph, checks) = try checkedPage()
    let style = PageComputedStyle(inlineStyles: checks)

    #expect(
      style.propertyValue("margin-inline", of: paragraph, pseudoElement: nil, in: tree) == "1px")
    #expect(style.propertyValue("nonsense", of: paragraph, pseudoElement: nil, in: tree).isEmpty)
  }
}
