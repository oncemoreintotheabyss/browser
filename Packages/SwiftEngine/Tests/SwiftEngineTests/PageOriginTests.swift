import DOM
import DocumentLoader
import JavaScriptCoreEngine
import Testing
import Typesetting

@testable import SwiftEngine

/// What a page's scripts read of where its document came from (`pages/origin.no-charset.html`).
@MainActor
@Suite struct PageOriginTests {
  private func run(_ name: String) async throws -> LoadedDocument {
    let scripting = PageScripting(
      engine: JavaScriptCoreEngine(),
      fetcher: ScriptFetcher(fetcher: TransportSubresourceFetcher(transport: FixtureTransport())),
      textMeasurer: FixedWidthTextMeasurer())
    let fetched = try await DocumentFetcher(transport: FixtureTransport())
      .fetchedDocument(at: FixtureTransport.url(name))
    return await scripting.run(fetched, environment: .testPage).document
  }

  @Test func scriptsReadTheirDocumentsOriginAndEncoding() async throws {
    let document = try await run("origin.no-charset.html")
    let dom = document.tree.dom
    let root = try #require(
      dom.descendants(of: document.document).first { dom.localName(of: $0) == "html" })

    #expect(dom.attribute("data-origin", of: root) == "https://example.test")
    #expect(dom.attribute("data-domain", of: root) == "example.test")
    #expect(dom.attribute("data-encoding", of: root) == "windows-1252")
  }

  @Test func aDocumentWithoutScriptsKeepsItsOrigin() async throws {
    let document = try await run("noscript.html")
    #expect(document.tree.dom.origin(of: document.document) == .tuple("https://example.test"))
    #expect(
      document.tree.dom.url(of: document.document)
        == FixtureTransport.url("noscript.html").serialized)
  }
}
