import DOM
import DocumentLoader
import JavaScriptCoreEngine
import Testing
import Typesetting

@testable import SwiftEngine

/// A page's URLs, headers, forms, text encodings, and base64 (`pages/urls.html`), over the
/// packages that own their rules.
@MainActor
@Suite struct PageURLTests {
  @Test func scriptsHaveTheClassesOfRequestsAndBodies() async throws {
    let scripting = PageScripting(
      engine: JavaScriptCoreEngine(),
      fetcher: ScriptFetcher(fetcher: TransportSubresourceFetcher(transport: FixtureTransport())),
      textMeasurer: FixedWidthTextMeasurer())
    let fetched = try await DocumentFetcher(transport: FixtureTransport())
      .fetchedDocument(at: FixtureTransport.url("urls.html"))
    let document = await scripting.run(fetched, environment: .testPage).document
    let dom = document.tree.dom
    let root = try #require(
      dom.descendants(of: document.document).first { dom.localName(of: $0) == "html" })

    #expect(dom.attribute("data-url", of: root) == "https://example.test:8443/other?q=1#end")
    #expect(dom.attribute("data-headers", of: root) == "1, 2")
    #expect(
      dom.attribute("data-request", of: root) == FixtureTransport.url("first.html").serialized)
    #expect(dom.attribute("data-host", of: root) == "example.test")
    #expect(dom.attribute("data-query", of: root) == "a b")
    #expect(dom.attribute("data-text", of: root) == "é")
    #expect(dom.attribute("data-form", of: root) == "value")
    #expect(dom.attribute("data-response", of: root) == "201")
    #expect(dom.attribute("data-bytes", of: root) == "195,169")
    #expect(dom.attribute("data-base64", of: root) == "cGFnZQ==page")
  }
}
