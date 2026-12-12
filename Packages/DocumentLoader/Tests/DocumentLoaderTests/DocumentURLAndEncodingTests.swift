import DOM
import Testing
import WebURL

@testable import DocumentLoader

/// The URL and encoding a loaded document's node carries in the DOM, which `document.URL` and
/// `characterSet` read.
@Suite struct DocumentURLAndEncodingTests {
  static let loader = DocumentLoaderTests.loader

  @Test func theDocumentNodeHasTheFinalURL() async throws {
    let loaded = try await Self.loader.load(DocumentLoaderTests.web("redirect"))

    #expect(loaded.tree.dom.url(of: loaded.document) == "https://example.test/koi8-r.html")
  }

  @Test func theDocumentNodeHasTheEncodingItWasDecodedWith() async throws {
    let loaded = try await Self.loader.load(DocumentLoaderTests.web("charset-header.html"))

    #expect(loaded.tree.dom.encodingName(of: loaded.document) == "windows-1251")
  }

  @Test func aReparseSetsTheChangedEncoding() async throws {
    let loaded = try await Self.loader.load(DocumentLoaderTests.web("late-meta.html"))

    #expect(loaded.tree.dom.encodingName(of: loaded.document) == "windows-1251")
    #expect(loaded.tree.dom.url(of: loaded.document) == "https://example.test/late-meta.html")
  }

  @Test func aFileURLIsTheDocumentURL() async throws {
    let url = try DocumentLoaderTests.file("koi8-r.html")
    let loaded = try await Self.loader.load(url)

    #expect(loaded.tree.dom.url(of: loaded.document) == url.serialized)
    #expect(loaded.tree.dom.encodingName(of: loaded.document) == "KOI8-R")
  }
}
