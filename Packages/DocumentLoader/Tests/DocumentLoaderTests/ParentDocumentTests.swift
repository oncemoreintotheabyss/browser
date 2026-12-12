import DOM
import Testing
import TextEncoding

@testable import DocumentLoader

/// Step 6 of the encoding sniffing algorithm: a frame takes its parent document's encoding
/// when the two are same origin and the parent's encoding is not UTF-16.
@Suite struct ParentDocumentTests {
  static let origin = DocumentOrigin.tuple("https://example.test")

  @Test func aSameOriginParentPassesItsEncodingOn() {
    let parent = ParentDocument(encoding: .windows1253, origin: Self.origin)

    #expect(parent.encoding(inheritedBy: Self.origin) == .windows1253)
  }

  @Test func aCrossOriginParentPassesNothingOn() {
    let parent = ParentDocument(encoding: .windows1253, origin: .tuple("https://other.test"))

    #expect(parent.encoding(inheritedBy: Self.origin) == nil)
  }

  @Test func aUTF16ParentPassesNothingOn() {
    let littleEndian = ParentDocument(encoding: .utf16LE, origin: Self.origin)
    let bigEndian = ParentDocument(encoding: .utf16BE, origin: Self.origin)

    #expect(littleEndian.encoding(inheritedBy: Self.origin) == nil)
    #expect(bigEndian.encoding(inheritedBy: Self.origin) == nil)
  }

  @Test func anOpaqueParentPassesNothingOnToAnotherOpaqueOrigin() {
    let parent = ParentDocument(encoding: .windows1253, origin: .opaque(OpaqueOriginID()))

    #expect(parent.encoding(inheritedBy: .opaque(OpaqueOriginID())) == nil)
  }

  @Test func aLoadedDocumentIsAParent() async throws {
    let loaded = try await DocumentLoaderTests.loader.load(DocumentLoaderTests.web("koi8-r.html"))
    let parent = ParentDocument(loaded)

    #expect(parent == ParentDocument(encoding: .koi8R, origin: Self.origin))
  }

  @Test func aFrameWithNoDeclarationTakesASameOriginParentsEncoding() async throws {
    let parent = ParentDocument(encoding: .utf8, origin: Self.origin)
    let url = try DocumentLoaderTests.web("utf-8.html")
    let loaded = try await DocumentLoaderTests.loader.load(url, parent: parent)

    #expect(loaded.encoding == .utf8)
    #expect(loaded.confidence == .tentative)
    #expect(DocumentLoaderTests.title(of: loaded) == "café")
  }

  @Test func aFrameWithNoDeclarationIgnoresACrossOriginParent() async throws {
    let parent = ParentDocument(encoding: .utf8, origin: .tuple("https://other.test"))
    let url = try DocumentLoaderTests.web("utf-8.html")
    let loaded = try await DocumentLoaderTests.loader.load(url, parent: parent)

    #expect(loaded.encoding == .windows1252)
  }

  @Test func aFramesMetaBeatsItsParent() async throws {
    let parent = ParentDocument(encoding: .utf8, origin: Self.origin)
    let loaded = try await DocumentLoaderTests.loader.load(
      DocumentLoaderTests.web("koi8-r.html"), parent: parent)

    #expect(loaded.encoding == .koi8R)
  }
}
