import DOM
import DocumentParser
import Foundation
import Testing

@testable import WPTPagePolicies

/// The fixture page's paragraph, and its computed style once its inline styles are checked as
/// an engine checks them.
@MainActor
private struct CheckedPage {
  let tree: DocumentTree
  let paragraph: NodeID
  let inlineStyles: PageInlineStyles
  private let blocked = BlockedInlineStyles()

  init() throws {
    inlineStyles = PageInlineStyles(
      policies: PagePolicies(servedHeaders: []), blocked: blocked)
    let html = try String(
      contentsOf: Suite.fixture("content-security-policy/inline-styles.html"), encoding: .utf8)
    var tree = DocumentTree()
    let document = tree.parseDocument(html)
    for sheet in tree.dom.elements(withTagName: "style", in: document) {
      _ = inlineStyles.styleElement(
        sheet, text: tree.dom.textContent(of: sheet) ?? "",
        nonce: tree.dom.attribute("nonce", of: sheet) ?? "", isParserInserted: true, in: tree.dom)
    }
    paragraph = try #require(tree.dom.elements(withTagName: "p", in: document).first)
    let value = try #require(tree.dom.attribute("style", of: paragraph))
    _ = inlineStyles.styleAttribute(paragraph, value: value, isParserInserted: true, in: tree.dom)
    self.tree = tree
  }

  func value(_ property: String) -> String {
    blocked.computedStyle
      .propertyValue(property, of: paragraph, pseudoElement: nil, in: tree)
  }
}

@MainActor
@Suite struct PageInlineStylesTests {
  @Test func anInlineStyleAppliesOnlyWhereThePolicyAllowsIt() throws {
    let page = try CheckedPage()

    #expect(page.value("margin-top") == "1px")
    #expect(page.value("margin-left") == "1px")
    #expect(page.value("margin-right") == "1px")
  }

  @Test func aStyleAttributeAScriptWroteAppliesWhateverThePolicySays() throws {
    let page = try CheckedPage()
    page.inlineStyles.styleAttributeApplies(page.paragraph, in: page.tree.dom)

    #expect(page.value("margin-right") == "2px")
  }

  @Test func aFlowRelativePropertyHasAValueAndAnUnknownOneNone() throws {
    let page = try CheckedPage()

    #expect(page.value("margin-inline") == "1px")
    #expect(page.value("nonsense").isEmpty)
  }
}
