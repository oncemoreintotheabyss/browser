import DOM
import Infra
import Testing

@testable import HTMLElements

/// HTML's "encoding-parse a URL": a special URL's query is percent-encoded in
/// the document's encoding, its fragment always in UTF-8.
///
/// https://html.spec.whatwg.org/multipage/urls-and-fetching.html#encoding-parsing-a-url
@Suite struct DocumentEncodingTests {
  var tree = DOMTree()
  let document: NodeID
  let link: HTMLHyperlinkElementUtils

  init() {
    document = tree.createDocument(language: .html)
    tree.setURL("https://example.com/dir/page.html", of: document)
    let anchor = tree.createElement(localName: "a", namespace: .htmlNamespace, in: document)
    link = HTMLHyperlinkElementUtils(anchor)
  }

  @Test mutating func theQueryIsEncodedInTheDocumentsEncoding() {
    tree.setEncodingName("windows-1252", of: document)
    link.setHref("?\u{E9}#\u{E9}", in: &tree)
    #expect(link.href(in: tree) == "https://example.com/dir/page.html?%E9#%C3%A9")
    #expect(link.search(in: tree) == "?%E9")
  }

  @Test mutating func aScalarTheEncodingLacksBecomesANumericReference() {
    tree.setEncodingName("Shift_JIS", of: document)
    link.setHref("?\u{2212}\u{1F600}", in: &tree)
    #expect(link.search(in: tree) == "?%81|%26%23128512%3B")
  }

  @Test mutating func utf16DocumentsEncodeTheQueryAsUTF8() {
    tree.setEncodingName("UTF-16LE", of: document)
    link.setHref("?\u{E9}", in: &tree)
    #expect(link.search(in: tree) == "?%C3%A9")
  }

  @Test mutating func aNonSpecialURLsQueryIsUTF8() {
    tree.setEncodingName("windows-1252", of: document)
    link.setHref("web+demo:/?\u{E9}", in: &tree)
    #expect(link.search(in: tree) == "?%C3%A9")
  }

  @Test mutating func theBaseElementsHrefIsEncodedInTheDocumentsEncoding() throws {
    tree.setEncodingName("windows-1252", of: document)
    let base = tree.createElement(localName: "base", namespace: .htmlNamespace, in: document)
    tree.setAttribute(Attribute(localName: "href", value: "/base?\u{E9}"), on: base)
    _ = try tree.append(base, to: document)
    #expect(tree.baseURL(of: document).serialized == "https://example.com/base?%E9")
  }
}
