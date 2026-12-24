import DOM
import DocumentLoaderTestSupport
import DocumentParser
import Fetch
import Foundation
import Testing
import TextEncoding
import WebURL

@testable import DocumentLoader

/// Loading from `file` URLs (real files in `Tests/Fixtures/Responses/`) and from `https` URLs
/// (the same files through Fetch over `FixtureNetwork`).
@Suite struct DocumentLoaderTests {
  static let loader = DocumentLoader(transport: FixtureNetwork.transport)

  static func web(_ name: String) throws -> WebURL {
    try #require(WebURL("https://example.test/\(name)"))
  }

  static func file(_ name: String) throws -> WebURL {
    let path = FixtureNetwork.folder.appending(path: name).absoluteString
    return try #require(WebURL(path))
  }

  static func title(of loaded: LoadedDocument) -> String? {
    let dom = loaded.tree.dom
    let title = dom.elements(withTagName: "title", in: loaded.document).first
    return title.map { dom.textContent(of: $0) ?? "" }
  }

  @Test func loadsAFileAndSniffsItsMeta() async throws {
    let url = try Self.file("koi8-r.html")
    let loaded = try await Self.loader.load(url)

    #expect(loaded.url == url)
    #expect(loaded.mimeType.essence == "text/html")
    #expect(loaded.encoding == .koi8R)
    // The prescan's guess is tentative; the parser meeting the same `meta` makes it certain.
    #expect(loaded.confidence == .certain)
    #expect(Self.title(of: loaded) == "Привет")
  }

  @Test func followsARedirectAndTakesTheFinalURL() async throws {
    let loaded = try await Self.loader.load(Self.web("redirect"))

    #expect(loaded.url == (try Self.web("koi8-r.html")))
    #expect(Self.title(of: loaded) == "Привет")
  }

  @Test func theContentTypeCharsetIsCertain() async throws {
    let loaded = try await Self.loader.load(Self.web("charset-header.html"))

    #expect(loaded.mimeType.serialized == "text/html;charset=windows-1251")
    #expect(loaded.encoding == .windows1251)
    #expect(loaded.confidence == .certain)
    #expect(Self.title(of: loaded) == "Привет")
  }

  @Test func aMetaPastThePrescanChangesTheEncoding() async throws {
    let loaded = try await Self.loader.load(Self.web("late-meta.html"))

    #expect(loaded.encoding == .windows1251)
    #expect(loaded.confidence == .certain)
    #expect(Self.title(of: loaded) == "Привет")
  }

  @Test func aByteOrderMarkDecidesAndIsCertain() async throws {
    let loaded = try await Self.loader.load(Self.web("utf-16le-bom.html"))

    #expect(loaded.encoding == .utf16LE)
    #expect(loaded.confidence == .certain)
    #expect(Self.title(of: loaded) == "Привет")
  }

  @Test func localFilesAreCheckedForUTF8() async throws {
    let local = try await Self.loader.load(Self.file("utf-8.html"))
    let remote = try await Self.loader.load(Self.web("utf-8.html"))

    #expect(local.encoding == .utf8)
    #expect(local.confidence == .tentative)
    #expect(Self.title(of: local) == "café")
    #expect(remote.encoding == .windows1252)
    #expect(remote.confidence == .tentative)
    #expect(Self.title(of: remote) == "cafÃ©")
  }

  @Test func aFileWithoutAnExtensionIsSniffedAsHTML() async throws {
    let loaded = try await Self.loader.load(Self.file("no-extension"))

    #expect(loaded.mimeType.essence == "text/html")
  }

  @Test func aResponseWithoutAContentTypeIsSniffed() async throws {
    let html = try await Self.loader.load(Self.web("no-extension"))
    #expect(html.mimeType.essence == "text/html")

    let plain = MIMEType(type: "text", subtype: "plain")
    await #expect(throws: LoadingError.unsupportedMIMEType(plain)) {
      try await Self.loader.load(Self.web("no-extension-plain"))
    }
    await #expect(throws: LoadingError.unsupportedMIMEType(plain)) {
      try await Self.loader.load(Self.file("no-extension-plain"))
    }
  }

  @Test func refusesAResponseThatIsNotHTML() async throws {
    let plain = MIMEType(type: "text", subtype: "plain")
    await #expect(throws: LoadingError.unsupportedMIMEType(plain)) {
      try await Self.loader.load(Self.web("plain.txt"))
    }
    await #expect(throws: LoadingError.unsupportedMIMEType(plain)) {
      try await Self.loader.load(Self.file("plain.txt"))
    }
  }

  @Test func refusesOtherSchemes() async throws {
    let url = try #require(WebURL("ftp://example.test/page.html"))
    await #expect(throws: LoadingError.unsupportedScheme("ftp")) {
      try await Self.loader.load(url)
    }
  }

  @Test func loadsDataAndAboutBlankThroughFetch() async throws {
    let data = try await Self.loader.load(try #require(WebURL("data:text/html,<title>hi</title>")))
    #expect(Self.title(of: data) == "hi")
    let blank = try await Self.loader.load(try #require(WebURL("about:blank")))
    #expect(blank.mimeType.serialized == "text/html;charset=utf-8")
    #expect(blank.encoding == .utf8)
  }

  @Test func noSniffKeepsAnUntypedResponseFromBeingHTML() async throws {
    let plain = MIMEType(type: "text", subtype: "plain")
    await #expect(throws: LoadingError.unsupportedMIMEType(plain)) {
      try await Self.loader.load(Self.web("nosniff-untyped"))
    }
  }

  @Test func aNetworkFailureKeepsItsKind() async throws {
    await #expect {
      try await FixtureNetwork.transport.fetch(Self.web("missing.html"))
    } throws: { error in
      (error as? NetworkError)?.kind == .other
    }
  }

  @Test func reportsAFileThatCannotBeRead() async throws {
    let url = try Self.file("missing.html")
    let path = FixtureNetwork.folder.appending(path: "missing.html").path(percentEncoded: false)
    await #expect(throws: LoadingError.unreadableFile(path: path)) {
      try await Self.loader.load(url)
    }
  }

  @Test func reportsATransportFailure() async throws {
    await #expect(throws: LoadingError.self) {
      try await Self.loader.load(Self.web("missing.html"))
    }
  }

  @Test func decodesWithoutParsing() async throws {
    let response = try await Self.loader.response(for: Self.web("koi8-r.html"))
    let decoded = try Self.loader.decode(response)

    #expect(decoded.text.contains("<title>Привет</title>"))
    // No parser met the `meta`, so the prescan's guess stays tentative.
    #expect(decoded.encoding == SniffedEncoding(encoding: .koi8R, confidence: .tentative))
  }

  @Test func decodingRefusesAResponseThatIsNotHTML() async throws {
    let response = try await Self.loader.response(for: Self.web("plain.txt"))

    #expect(throws: LoadingError.unsupportedMIMEType(MIMEType(type: "text", subtype: "plain"))) {
      try Self.loader.decode(response)
    }
  }

  @Test func bytesHandedOverWithoutAContentTypeAreHTML() throws {
    let url = try #require(WebURL("about:blank"))
    let body = Array("Plain words, then <b>bold</b>".utf8)
    let loaded = try Self.loader.document(
      from: TransportResponse(url: url, contentType: nil, body: body))
    #expect(loaded.mimeType.essence == "text/html")

    let unknown = TransportResponse(url: url, contentType: "unknown/unknown", body: body)
    #expect(throws: LoadingError.unsupportedMIMEType(MIMEType(type: "text", subtype: "plain"))) {
      try Self.loader.document(from: unknown)
    }
  }

  @Test func responsesSayWhatSniffingFound() async throws {
    let response = try await Self.loader.response(for: Self.web("no-extension-plain"))
    #expect(response.contentType == "text/plain")
  }

  @Test func passesTheScriptingFlagToTheParser() throws {
    let url = try #require(WebURL("https://example.test/"))
    let body = Array("<noscript><p>x</p></noscript>".utf8)
    let response = TransportResponse(url: url, contentType: "text/html", body: body)
    let loaded = try DocumentLoader(isScriptingEnabled: true).document(from: response)

    #expect(loaded.tree.dom.elements(withTagName: "p", in: loaded.document).isEmpty)
  }
}
