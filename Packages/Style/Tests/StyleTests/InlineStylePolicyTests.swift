import DOM
import DocumentParser
import Style
import StyleOutput
import Testing

/// `style` elements and `style` attributes that an `InlineStylePolicy` (the document's Content
/// Security Policy, in the engine) blocks do not apply: `Tests/Fixtures/InlineStyles/page.html`,
/// where each rule gives a color whose red channel names it, and the policy blocks whatever
/// mentions "blocked".
struct InlineStylePolicyTests {
  struct BlockingPolicy: InlineStylePolicy {
    func allowsStyleElement(_ element: NodeID, text: String, in tree: DOMTree) -> Bool {
      !text.contains("blocked")
    }

    func allowsStyleAttribute(_ element: NodeID, value: String, in tree: DOMTree) -> Bool {
      !value.contains("blocked")
    }
  }

  private func reds(policy: (any InlineStylePolicy)?) throws -> [String: Int] {
    var tree = DocumentTree()
    let document = tree.parseDocument(try Fixtures.text("InlineStyles/page.html"))
    let dom = tree.dom
    let resolver = StyleResolver(
      stylesheets: [Stylesheet.userAgentHTML]
        + DocumentStylesheets.authorStylesheets(in: dom, document: document, policy: policy),
      environment: MediaEnvironment(width: 800, height: 600))
    let styled = resolver.style(dom, document: document, policy: policy)
    var reds: [String: Int] = [:]
    for element in dom.descendants(of: document) {
      guard let id = dom.attribute("id", of: element), let style = styled.style(of: element)
      else { continue }
      reds[id] = Int((style.color.red * 255).rounded())
    }
    return reds
  }

  @Test func everythingAppliesWithoutAPolicy() throws {
    #expect(
      try reds(policy: nil) == [
        "allowed-rule": 1, "blocked-rule": 2, "allowed-attribute": 3, "blocked-attribute": 4,
      ])
  }

  @Test func whatThePolicyBlocksDoesNotApply() throws {
    #expect(
      try reds(policy: BlockingPolicy()) == [
        "allowed-rule": 1, "blocked-rule": 0, "allowed-attribute": 3, "blocked-attribute": 0,
      ])
  }
}
