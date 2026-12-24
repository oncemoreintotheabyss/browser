import DOM
import DocumentLoaderTestSupport
import Testing
import TextEncoding

@testable import DocumentLoader

/// Text files shown as documents: HTML's "page load processing model for text files", a
/// synthesized document whose body is one `pre` element holding the text.
@Suite struct TextDocumentTests {
  static let loader = DocumentLoader(transport: FixtureNetwork.transport, loadsTextDocuments: true)

  /// The text of the document's only `pre` element, or nil when it does not have exactly one.
  static func preText(of loaded: LoadedDocument) -> String? {
    let dom = loaded.tree.dom
    let pres = dom.elements(withTagName: "pre", in: loaded.document)
    guard pres.count == 1 else { return nil }
    return dom.textContent(of: pres[0])
  }

  @Test func aTextFileIsAPreElementHoldingItsText() async throws {
    let loaded = try await Self.loader.load(DocumentLoaderTests.web("plain.txt"))

    #expect(loaded.mimeType.essence == "text/plain")
    #expect(Self.preText(of: loaded) == "<title>Not HTML</title>\n")
    #expect(loaded.tree.dom.elements(withTagName: "title", in: loaded.document).isEmpty)
  }

  @Test func itsHeadHasAStyleSheetThatWrapsLongLines() async throws {
    let loaded = try await Self.loader.load(DocumentLoaderTests.web("plain.txt"))
    let dom = loaded.tree.dom
    let head = try #require(dom.elements(withTagName: "head", in: loaded.document).first)
    let styles = dom.elements(withTagName: "style", in: head)

    #expect(
      styles.map { dom.textContent(of: $0) } == [
        "pre { word-wrap: break-word; white-space: pre-wrap; }"
      ]
    )
  }

  @Test func theDocumentCarriesItsURLAndEncoding() async throws {
    let url = try DocumentLoaderTests.web("charset.txt")
    let loaded = try await Self.loader.load(url)

    #expect(loaded.tree.dom.url(of: loaded.document) == url.serialized)
    #expect(loaded.tree.dom.encodingName(of: loaded.document) == "UTF-8")
  }

  @Test func theContentTypeCharsetDecidesTheEncoding() async throws {
    let loaded = try await Self.loader.load(DocumentLoaderTests.web("charset.txt"))

    #expect(loaded.encoding == .utf8)
    #expect(loaded.confidence == .certain)
    #expect(Self.preText(of: loaded) == "Café\n")
  }

  @Test func aMetaInTheTextDoesNotDecideTheEncoding() async throws {
    let loaded = try await Self.loader.load(DocumentLoaderTests.web("plain-meta.txt"))

    #expect(loaded.encoding == .windows1252)
    #expect(Self.preText(of: loaded) == "<meta charset=utf-8>\nCafÃ©\n")
  }

  @Test func aLocalTextFileIsCheckedForUTF8() async throws {
    let loaded = try await Self.loader.load(DocumentLoaderTests.file("plain-meta.txt"))

    #expect(loaded.encoding == .utf8)
    #expect(Self.preText(of: loaded) == "<meta charset=utf-8>\nCafé\n")
  }

  @Test(arguments: [
    ("data.json", "application/json"),
    ("script.js", "text/javascript"),
    ("style.css", "text/css"),
  ])
  func otherTextTypesAreTextDocuments(name: String, essence: String) async throws {
    let loaded = try await Self.loader.load(DocumentLoaderTests.web(name))

    #expect(loaded.mimeType.essence == essence)
    #expect(Self.preText(of: loaded) != nil)
  }

  @Test func theDocumentsContentTypeIsTheEssenceOfItsMIMEType() async throws {
    let loaded = try await Self.loader.load(DocumentLoaderTests.web("charset.txt"))

    #expect(loaded.tree.dom.contentType(of: loaded.document) == "text/plain")
  }

  @Test func aCSSFileIsATextCSSDocument() async throws {
    let loaded = try await Self.loader.load(DocumentLoaderTests.web("style.css"))

    #expect(loaded.tree.dom.contentType(of: loaded.document) == "text/css")
  }

  @Test func htmlIsStillParsedAsHTML() async throws {
    let loaded = try await Self.loader.load(DocumentLoaderTests.web("koi8-r.html"))

    #expect(Self.preText(of: loaded) == nil)
    #expect(DocumentLoaderTests.title(of: loaded) == "Привет")
  }

  @Test func otherTypesAreStillRefused() async throws {
    let png = MIMEType(type: "image", subtype: "png")
    await #expect(throws: LoadingError.unsupportedMIMEType(png)) {
      try await Self.loader.load(DocumentLoaderTests.web("picture.png"))
    }
  }
}
