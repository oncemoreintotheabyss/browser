import DOM
import DocumentLoaderTestSupport
import Testing
import TextEncoding

@testable import DocumentLoader

/// Responses with an XML MIME type load as XML documents, parsed by XMLSyntax through
/// DocumentParser, as HTML's "page load processing model for XML files" says.
@Suite struct XMLDocumentTests {
  static let loader = DocumentLoader(transport: FixtureNetwork.transport)

  @Test func anXHTMLResponseLoadsAsAnXMLDocument() async throws {
    let loaded = try await Self.loader.load(DocumentLoaderTests.web("page.xhtml"))
    let dom = loaded.tree.dom

    #expect(loaded.mimeType.essence == "application/xhtml+xml")
    #expect(!dom.isHTMLDocument(loaded.document))
    #expect(dom.contentType(of: loaded.document) == "application/xhtml+xml")
    let paragraphs = dom.elements(withTagName: "p", in: loaded.document)
    #expect(paragraphs.map { dom.textContent(of: $0) } == ["First"])
    #expect(loaded.xmlError == nil)
  }

  @Test func theDocumentCarriesItsURLAndEncoding() async throws {
    let url = try DocumentLoaderTests.web("page.xhtml")
    let loaded = try await Self.loader.load(url)

    #expect(loaded.tree.dom.url(of: loaded.document) == url.serialized)
    #expect(loaded.tree.dom.encodingName(of: loaded.document) == "UTF-8")
    #expect(loaded.confidence == .certain)
  }

  @Test func theXMLDeclarationDecidesTheEncoding() async throws {
    let loaded = try await Self.loader.load(DocumentLoaderTests.web("declared-windows-1252.xml"))

    #expect(loaded.encoding == .windows1252)
    #expect(Self.paragraphText(of: loaded) == ["Café"])
  }

  @Test func theContentTypeCharsetComesBeforeTheDeclaration() async throws {
    let loaded = try await Self.loader.load(
      DocumentLoaderTests.web("charset-over-declaration.xml"))

    #expect(loaded.mimeType.essence == "text/xml")
    #expect(loaded.encoding == .utf8)
    #expect(Self.paragraphText(of: loaded) == ["Café"])
  }

  @Test func aWellFormednessErrorKeepsWhatWasBuiltAndTheError() async throws {
    let loaded = try await Self.loader.load(DocumentLoaderTests.web("mismatched-end-tag.xml"))
    let dom = loaded.tree.dom

    #expect(loaded.xmlError != nil)
    #expect(dom.elements(withTagName: "kept", in: loaded.document).count == 1)
  }

  @Test func bytesThatDoNotDecodeGiveAnEmptyDocumentAndTheError() async throws {
    let loaded = try await Self.loader.load(DocumentLoaderTests.web("invalid-utf-8.xml"))

    #expect(loaded.xmlError?.code == .invalidByteSequence)
    #expect(loaded.tree.dom.firstChild(of: loaded.document) == nil)
  }

  static func paragraphText(of loaded: LoadedDocument) -> [String?] {
    let dom = loaded.tree.dom
    return dom.elements(withTagName: "p", in: loaded.document).map { dom.textContent(of: $0) }
  }
}
