import Testing

@testable import DOM

/// The document's origin: a tuple origin by its serialization, or an opaque
/// origin with an identity of its own.
///
/// https://dom.spec.whatwg.org/#concept-document-origin
@Suite struct DocumentOriginTests {
  var tree = DOMTree()

  @Test func opaqueOriginsAreEachUnique() {
    let first = OpaqueOriginID()
    let second = OpaqueOriginID()
    #expect(first != second)
    #expect(DocumentOrigin.opaque(first) == .opaque(first))
    #expect(DocumentOrigin.opaque(first) != .opaque(second))
  }

  @Test func tupleOriginsCompareBySerialization() {
    #expect(DocumentOrigin.tuple("https://example.com") == .tuple("https://example.com"))
    #expect(DocumentOrigin.tuple("https://example.com") != .tuple("http://example.com"))
  }

  @Test func serialization() {
    let tuple = DocumentOrigin.tuple("https://example.com:8080")
    #expect(tuple.serialized == "https://example.com:8080")
    #expect(DocumentOrigin.opaque(OpaqueOriginID()).serialized == "null")
  }

  // "Unless stated otherwise, a document's ... origin is an opaque origin."
  @Test mutating func newDocumentsHaveDistinctOpaqueOrigins() {
    let first = tree.createDocument(language: .html)
    let second = tree.createDocument(language: .html)
    guard case .opaque = tree.origin(of: first) else {
      Issue.record("a new document's origin is not opaque")
      return
    }
    #expect(tree.origin(of: first) != tree.origin(of: second))
  }

  @Test mutating func setOriginAndReadItFromAnyNode() {
    let document = tree.createDocument(language: .html)
    tree.setOrigin(.tuple("https://example.com"), of: document)
    let text = tree.createTextNode("x", in: document)
    #expect(tree.origin(of: document) == .tuple("https://example.com"))
    #expect(tree.origin(of: text) == .tuple("https://example.com"))
  }

  @Test mutating func settingOnANonDocumentDoesNothing() {
    let document = tree.createDocument(language: .html)
    let before = tree.origin(of: document)
    let text = tree.createTextNode("x", in: document)
    tree.setOrigin(.tuple("https://example.com"), of: text)
    #expect(tree.origin(of: document) == before)
  }

  // An about:blank document inherits its creator's origin by copying the
  // value, identity included.
  @Test mutating func copyingAnOpaqueOriginKeepsItsIdentity() {
    let parent = tree.createDocument(language: .html)
    let child = tree.createDocument(language: .html)
    tree.setOrigin(tree.origin(of: parent), of: child)
    #expect(tree.origin(of: child) == tree.origin(of: parent))
  }

  // "clone a single node": the copy's origin is the document's.
  @Test mutating func cloneCarriesTheOrigin() {
    let document = tree.createDocument(language: .html)
    let copy = tree.clone(document)
    #expect(tree.origin(of: copy) == tree.origin(of: document))
  }
}
