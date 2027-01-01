import DOM
import DisplayList
import DocumentLoader
import Fetch
import Foundation
import JavaScriptCoreEngine
import Style
import Testing
import Typesetting

@testable import SwiftEngine

/// Page scripts read and change their document as it is parsed
/// (`pages/scripts-change-the-document.html`), and the page shows what they left.
@MainActor
@Suite struct ScriptedDocumentTests {
  private let page = SwiftPage(
    fetcher: DocumentFetcher(transport: FixtureTransport()),
    textMeasurer: FixedWidthTextMeasurer()
  )

  private func element(_ id: String, in loaded: LoadedDocument) throws -> NodeID {
    let dom = loaded.tree.dom
    return try #require(
      dom.descendants(of: loaded.document).first { dom.attribute("id", of: $0) == id })
  }

  @Test func thePageShowsWhatItsScriptMade() async throws {
    page.viewportDidChange(to: Size(width: 600, height: 400), scale: 1)
    page.load(
      URL(string: FixtureTransport.url("scripts-change-the-document.html").serialized)!)
    try await wait { !page.isLoading && page.rendered != nil }

    let loaded = try #require(page.document?.loaded)
    let added = try element("added", in: loaded)
    let measured = try element("measured", in: loaded)
    let style = try #require(page.rendered?.styledDocument.style(of: measured))
    #expect(page.title == "After the script")
    #expect(loaded.tree.dom.textContent(of: added) == "300px block")
    #expect(page.rendered?.styledDocument.style(of: added) != nil)
    #expect(Int((style.color.red * 255).rounded()) == 4)
    #expect(style.display != .none)
  }

  /// Runs the page's scripts under `headers`, and says whether its inline `onclick` ran.
  private func clickRan(headers: HeaderList) async throws -> Bool {
    let scripting = PageScripting(
      engine: JavaScriptCoreEngine(),
      fetcher: ScriptFetcher(fetcher: TransportSubresourceFetcher(transport: FixtureTransport())),
      textMeasurer: FixedWidthTextMeasurer())
    var fetched = try await DocumentFetcher(transport: FixtureTransport())
      .fetchedDocument(at: FixtureTransport.url("scripts-change-the-document.html"))
    fetched.headers = headers
    let result = await scripting.run(
      fetched, environment: .testPage)
    let dom = result.document.tree.dom
    return dom.descendants(of: result.document.document).contains {
      dom.attribute("data-clicked", of: $0) == "yes"
    }
  }

  @Test func aPolicyBlocksInlineEventHandlers() async throws {
    #expect(try await clickRan(headers: []))
    // The script has the nonce, so it runs; its button's handler does not.
    #expect(
      try await !clickRan(headers: [("Content-Security-Policy", "script-src 'nonce-abc'")]))
  }
}
