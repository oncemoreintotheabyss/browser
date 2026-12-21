import DOM
import Infra
import Testing

@testable import HTMLElements

/// The fallback base URL: an `iframe` `srcdoc` document's or an
/// `about:blank` document's about base URL, when it has one, and otherwise
/// the document's URL.
///
/// https://html.spec.whatwg.org/multipage/urls-and-fetching.html#fallback-base-url
@Suite struct FallbackBaseURLTests {
  var tree = DOMTree()
  let document: NodeID

  init() {
    document = tree.createDocument(language: .html)
  }

  @Test mutating func aSrcdocDocumentUsesItsAboutBaseURL() {
    tree.setURL("about:srcdoc", of: document)
    tree.setAboutBaseURL("https://example.com/dir/page.html", of: document)
    #expect(tree.baseURL(of: document).serialized == "https://example.com/dir/page.html")
  }

  @Test mutating func anAboutBlankDocumentUsesItsAboutBaseURL() {
    tree.setURL("about:blank#top", of: document)
    tree.setAboutBaseURL("https://example.com/dir/page.html", of: document)
    #expect(tree.baseURL(of: document).serialized == "https://example.com/dir/page.html")
  }

  @Test mutating func anAboutBlankDocumentWithoutOneUsesItsURL() {
    #expect(tree.baseURL(of: document).serialized == "about:blank")
  }

  @Test mutating func anyOtherDocumentIgnoresIt() {
    tree.setURL("https://example.org/", of: document)
    tree.setAboutBaseURL("https://example.com/dir/page.html", of: document)
    #expect(tree.baseURL(of: document).serialized == "https://example.org/")
  }

  @Test mutating func aBaseElementResolvesAgainstIt() throws {
    tree.setURL("about:srcdoc", of: document)
    tree.setAboutBaseURL("https://example.com/dir/page.html", of: document)
    let base = tree.createElement(localName: "base", namespace: .htmlNamespace, in: document)
    tree.setAttribute(Attribute(localName: "href", value: "other/"), on: base)
    _ = try tree.append(base, to: document)
    #expect(tree.baseURL(of: document).serialized == "https://example.com/dir/other/")
  }
}
