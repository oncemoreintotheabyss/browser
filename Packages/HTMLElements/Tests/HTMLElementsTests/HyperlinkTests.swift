import DOM
import Infra
import Testing

@testable import HTMLElements

/// `HTMLHyperlinkElementUtils` on one `a` element.
///
/// https://html.spec.whatwg.org/multipage/links.html#htmlhyperlinkelementutils
@Suite struct HyperlinkTests {
  var tree = DOMTree()
  let document: NodeID
  let link: HTMLHyperlinkElementUtils

  init() {
    document = tree.createDocument(language: .html)
    tree.setURL("https://example.com/dir/page.html", of: document)
    let anchor = tree.createElement(localName: "a", namespace: .htmlNamespace, in: document)
    link = HTMLHyperlinkElementUtils(anchor)
  }

  @Test func withoutAnHrefEverythingIsEmpty() {
    #expect(link.href(in: tree) == "")
    #expect(link.protocol(in: tree) == ":")
    #expect(link.origin(in: tree) == "")
    #expect(link.host(in: tree) == "")
    #expect(link.pathname(in: tree) == "")
  }

  @Test mutating func hrefResolvesAgainstTheDocumentBaseURL() {
    link.setHref("../a?b#c", in: &tree)
    #expect(link.href(in: tree) == "https://example.com/a?b#c")
    #expect(link.origin(in: tree) == "https://example.com")
    #expect(link.pathname(in: tree) == "/a")
    #expect(link.search(in: tree) == "?b")
    #expect(link.hash(in: tree) == "#c")
  }

  @Test mutating func anHrefThatFailsToParseIsReturnedAsItIs() {
    link.setHref("https://exa mple/", in: &tree)
    #expect(link.href(in: tree) == "https://exa mple/")
    #expect(link.protocol(in: tree) == ":")
  }

  @Test mutating func aSetterWritesTheWholeURLBackToHref() {
    link.setHref("x", in: &tree)
    link.setHost("example.org:8080", in: &tree)
    let href = tree.attribute(localName: "href", namespace: nil, of: link.element)
    #expect(href == "https://example.org:8080/dir/x")
  }

  @Test mutating func aSetterThatDoesNotApplyLeavesHrefAlone() {
    link.setHref("mailto:a@example.com", in: &tree)
    link.setUsername("user", in: &tree)
    link.setHost("example.org", in: &tree)
    let href = tree.attribute(localName: "href", namespace: nil, of: link.element)
    #expect(href == "mailto:a@example.com")
  }

  @Test mutating func settersDoNothingWithoutAURL() {
    link.setProtocol("http", in: &tree)
    link.setSearch("q", in: &tree)
    #expect(tree.attribute(localName: "href", namespace: nil, of: link.element) == nil)
  }
}
