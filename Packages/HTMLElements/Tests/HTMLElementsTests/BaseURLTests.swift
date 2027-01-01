import DOM
import Infra
import Testing

@testable import HTMLElements

/// The document base URL: the first `base` element with an `href`, resolved
/// against the document's URL, or the document's URL.
///
/// https://html.spec.whatwg.org/multipage/urls-and-fetching.html#document-base-url
@Suite struct BaseURLTests {
  var tree = DOMTree()
  let document: NodeID
  let head: NodeID

  init() throws {
    document = tree.createDocument(language: .html)
    tree.setURL("https://example.com/dir/page.html", of: document)
    let html = tree.createElement(localName: "html", namespace: .htmlNamespace, in: document)
    head = tree.createElement(localName: "head", namespace: .htmlNamespace, in: document)
    _ = try tree.append(html, to: document)
    _ = try tree.append(head, to: html)
  }

  mutating func appendBase(href: String?) throws -> NodeID {
    let base = tree.createElement(localName: "base", namespace: .htmlNamespace, in: document)
    if let href {
      tree.setAttribute(Attribute(localName: "href", value: href), on: base)
    }
    _ = try tree.append(base, to: head)
    return base
  }

  @Test func withoutABaseElementItIsTheDocumentsURL() {
    #expect(tree.baseURL(of: document).serialized == "https://example.com/dir/page.html")
  }

  @Test mutating func theFirstBaseWithAnHrefWins() throws {
    _ = try appendBase(href: nil)
    _ = try appendBase(href: "../other/")
    _ = try appendBase(href: "https://example.org/")
    #expect(tree.baseURL(of: head).serialized == "https://example.com/other/")
  }

  @Test mutating func aBaseHrefThatFailsToParseFallsBack() throws {
    _ = try appendBase(href: "https://exa mple.org/")
    #expect(tree.baseURL(of: document).serialized == "https://example.com/dir/page.html")
  }

  @Test(arguments: ["data:/,", "DATA:text/html,x", "javascript:/"])
  mutating func aDataOrJavaScriptBaseFallsBack(href: String) throws {
    _ = try appendBase(href: href)
    #expect(tree.baseURL(of: document).serialized == "https://example.com/dir/page.html")
  }

  @Test mutating func aBaseTheDocumentsPolicyBlocksFallsBack() throws {
    _ = try appendBase(href: "/blocked/")
    var asked: [String] = []
    let url = tree.baseURL(of: document) { base in
      asked.append(base.serialized)
      return false
    }
    #expect(url.serialized == "https://example.com/dir/page.html")
    #expect(asked == ["https://example.com/blocked/"])
  }

  @Test mutating func onlyTheFirstBaseWithAnHrefIsAskedAbout() throws {
    _ = try appendBase(href: "/blocked/")
    _ = try appendBase(href: "/allowed/")
    let url = tree.baseURL(of: document) { $0.serialized.hasSuffix("/allowed/") }
    #expect(url.serialized == "https://example.com/dir/page.html")
  }

  @Test mutating func aBaseInAnotherNamespaceDoesNotCount() throws {
    let base = tree.createElement(localName: "base", namespace: .svgNamespace, in: document)
    tree.setAttribute(Attribute(localName: "href", value: "https://example.org/"), on: base)
    _ = try tree.append(base, to: head)
    #expect(tree.baseURL(of: document).serialized == "https://example.com/dir/page.html")
  }

  @Test mutating func aDetachedBaseDoesNotCount() {
    let base = tree.createElement(localName: "base", namespace: .htmlNamespace, in: document)
    tree.setAttribute(Attribute(localName: "href", value: "https://example.org/"), on: base)
    #expect(tree.baseURL(of: document).serialized == "https://example.com/dir/page.html")
  }
}
