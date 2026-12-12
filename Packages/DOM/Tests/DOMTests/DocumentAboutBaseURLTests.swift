import Testing

@testable import DOM

/// The document's about base URL, kept as a string: null until whoever
/// creates a `srcdoc` or `about:blank` document sets it.
///
/// https://html.spec.whatwg.org/multipage/dom.html#concept-document-about-base-url
@Suite struct DocumentAboutBaseURLTests {
  var tree = DOMTree()

  @Test mutating func newDocumentHasNone() {
    let document = tree.createDocument(language: .html)
    #expect(tree.aboutBaseURL(of: document) == nil)
  }

  @Test mutating func anyNodeReadsItsNodeDocument() {
    let document = tree.createDocument(language: .html)
    tree.setAboutBaseURL("https://example.com/dir/", of: document)
    let text = tree.createTextNode("x", in: document)
    #expect(tree.aboutBaseURL(of: text) == "https://example.com/dir/")
  }

  @Test mutating func settingNilClearsIt() {
    let document = tree.createDocument(language: .html)
    tree.setAboutBaseURL("https://example.com/", of: document)
    tree.setAboutBaseURL(nil, of: document)
    #expect(tree.aboutBaseURL(of: document) == nil)
  }

  @Test mutating func settingOnANonDocumentDoesNothing() {
    let document = tree.createDocument(language: .html)
    let text = tree.createTextNode("x", in: document)
    tree.setAboutBaseURL("https://example.com/", of: text)
    #expect(tree.aboutBaseURL(of: document) == nil)
  }

  // "clone a single node" copies the URL but not the about base URL, which
  // belongs to how a browsing context made the document.
  @Test mutating func cloneDoesNotCarryIt() {
    let document = tree.createDocument(language: .html)
    tree.setAboutBaseURL("https://example.com/", of: document)
    let copy = tree.clone(document)
    #expect(tree.aboutBaseURL(of: copy) == nil)
  }
}
