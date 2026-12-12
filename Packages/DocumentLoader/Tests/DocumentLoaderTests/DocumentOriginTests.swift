import DOM
import Testing
import WebURL

@testable import DocumentLoader

/// The origin a loaded document's node gets from its URL.
@Suite struct DocumentOriginTests {
  static let loader = DocumentLoaderTests.loader

  @Test func anHTTPSDocumentHasItsURLsTupleOrigin() async throws {
    let loaded = try await Self.loader.load(DocumentLoaderTests.web("redirect"))

    #expect(loaded.tree.dom.origin(of: loaded.document) == .tuple("https://example.test"))
  }

  @Test func aFileDocumentHasAnOpaqueOrigin() async throws {
    let loaded = try await Self.loader.load(DocumentLoaderTests.file("koi8-r.html"))
    let origin = loaded.tree.dom.origin(of: loaded.document)

    #expect(origin.serialized == "null")
  }

  @Test func twoOpaqueDocumentsAreNotTheSameOrigin() async throws {
    let url = try DocumentLoaderTests.file("koi8-r.html")
    let first = try await Self.loader.load(url)
    let second = try await Self.loader.load(url)

    let firstOrigin = first.tree.dom.origin(of: first.document)
    let secondOrigin = second.tree.dom.origin(of: second.document)

    #expect(firstOrigin != secondOrigin)
  }
}
