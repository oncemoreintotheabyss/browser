import Testing

@testable import DOM

/// An origin's domain, which `document.domain` sets, and "same origin-domain",
/// which cross-document script access checks.
///
/// https://html.spec.whatwg.org/multipage/browsers.html#same-origin-domain
@Suite struct OriginDomainTests {
  var tree = DOMTree()

  mutating func makeDocument(_ origin: DocumentOrigin, domain: String? = nil) -> NodeID {
    let document = tree.createDocument(language: .html)
    tree.setOrigin(origin, of: document)
    if let domain { tree.setDomain(domain, of: document) }
    return document
  }

  @Test mutating func aDomainIsNullUntilSetAndReadFromAnyNode() {
    let document = makeDocument(.tuple("https://a.example.com"))
    let text = tree.createTextNode("x", in: document)
    #expect(tree.domain(of: document) == nil)

    tree.setDomain("example.com", of: document)
    #expect(tree.domain(of: text) == "example.com")
  }

  @Test mutating func anOpaqueOriginHasNoDomain() {
    let document = makeDocument(.opaque(OpaqueOriginID()), domain: "example.com")
    #expect(tree.domain(of: document) == nil)
  }

  @Test mutating func settingAnOriginClearsTheDomain() {
    let document = makeDocument(.tuple("https://a.example.com"), domain: "example.com")
    tree.setOrigin(.tuple("https://b.example.com"), of: document)
    #expect(tree.domain(of: document) == nil)
  }

  @Test mutating func settingOnANonDocumentDoesNothing() {
    let document = makeDocument(.tuple("https://a.example.com"))
    let text = tree.createTextNode("x", in: document)
    tree.setDomain("example.com", of: text)
    #expect(tree.domain(of: document) == nil)
  }

  @Test mutating func aDomainDoesNotChangeSameOrigin() {
    let first = makeDocument(.tuple("https://a.example.com"), domain: "example.com")
    let second = makeDocument(.tuple("https://a.example.com"))
    #expect(tree.origin(of: first) == tree.origin(of: second))
  }

  @Test mutating func sameOriginWithNoDomainsIsSameOriginDomain() {
    let first = makeDocument(.tuple("https://example.com"))
    let second = makeDocument(.tuple("https://example.com"))
    let other = makeDocument(.tuple("https://other.example"))
    #expect(tree.isSameOriginDomain(first, as: second))
    #expect(!tree.isSameOriginDomain(first, as: other))
  }

  @Test mutating func sameOriginWithOneDomainIsNotSameOriginDomain() {
    let first = makeDocument(.tuple("https://example.com"), domain: "example.com")
    let second = makeDocument(.tuple("https://example.com"))
    #expect(!tree.isSameOriginDomain(first, as: second))
  }

  @Test mutating func equalDomainsAndSchemesAreSameOriginDomain() {
    let first = makeDocument(.tuple("https://a.example.com"), domain: "example.com")
    let second = makeDocument(.tuple("https://b.example.com:8443"), domain: "example.com")
    #expect(tree.isSameOriginDomain(first, as: second))
  }

  @Test mutating func equalDomainsWithDifferentSchemesAreNot() {
    let first = makeDocument(.tuple("https://a.example.com"), domain: "example.com")
    let second = makeDocument(.tuple("http://b.example.com"), domain: "example.com")
    #expect(!tree.isSameOriginDomain(first, as: second))
  }

  @Test mutating func differentDomainsAreNot() {
    let first = makeDocument(.tuple("https://a.example.com"), domain: "a.example.com")
    let second = makeDocument(.tuple("https://a.example.com"), domain: "example.com")
    #expect(!tree.isSameOriginDomain(first, as: second))
  }

  @Test mutating func anOpaqueOriginIsSameOriginDomainOnlyWithItself() {
    let origin = DocumentOrigin.opaque(OpaqueOriginID())
    let first = makeDocument(origin)
    let second = makeDocument(origin)
    let other = makeDocument(.opaque(OpaqueOriginID()))
    #expect(tree.isSameOriginDomain(first, as: second))
    #expect(!tree.isSameOriginDomain(first, as: other))
  }

  @Test mutating func documentsInTwoTreesCompare() {
    let first = makeDocument(.tuple("https://a.example.com"), domain: "example.com")
    var otherTree = DOMTree()
    let second = otherTree.createDocument(language: .html)
    otherTree.setOrigin(.tuple("https://b.example.com"), of: second)
    otherTree.setDomain("example.com", of: second)
    #expect(tree.isSameOriginDomain(first, as: second, in: otherTree))
  }

  // "clone a single node": the copy's origin, domain included, is the document's.
  @Test mutating func cloneCarriesTheDomain() {
    let document = makeDocument(.tuple("https://a.example.com"), domain: "example.com")
    let copy = tree.clone(document)
    #expect(tree.domain(of: copy) == "example.com")
  }
}
