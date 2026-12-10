import DisplayList
import Foundation
import StyleOutput
import Testing
import Typesetting

@testable import SwiftEngine

/// A page's scripts run, so its `noscript` elements are hidden, as the HTML user agent
/// stylesheet's `@media (scripting)` rule says.
@MainActor
@Suite struct NoscriptTests {
  private let page = SwiftPage(
    fetcher: DocumentFetcher(transport: FixtureTransport()),
    textMeasurer: FixedWidthTextMeasurer()
  )

  @Test func noscriptIsHidden() async throws {
    page.viewportDidChange(to: Size(width: 800, height: 600), scale: 1)
    page.load(URL(string: FixtureTransport.url("noscript.html").serialized)!)
    try await wait { !page.isLoading && page.rendered != nil }

    let loaded = try #require(page.document?.loaded)
    let dom = loaded.tree.dom
    let notice = try #require(
      dom.descendants(of: loaded.document).first { dom.attribute("id", of: $0) == "notice" })
    #expect(page.rendered?.styledDocument.style(of: notice)?.display == Display.none)
  }
}
