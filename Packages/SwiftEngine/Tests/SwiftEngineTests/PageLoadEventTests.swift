import DOM
import DisplayList
import Foundation
import Testing
import Typesetting

@testable import SwiftEngine

/// A page's `DOMContentLoaded` and `load` (`pages/load-events*.html`).
@MainActor
@Suite struct PageLoadEventTests {
  private let page: SwiftPage

  init() {
    page = SwiftPage(
      fetcher: DocumentFetcher(transport: FixtureTransport()),
      textMeasurer: FixedWidthTextMeasurer(), stylesheetTimeLimit: .milliseconds(50))
    page.viewportDidChange(to: Size(width: 800, height: 600), scale: 1)
  }

  private func load(_ name: String) {
    page.load(URL(string: FixtureTransport.url(name).serialized)!)
  }

  /// The shown document's text, without the white space around it.
  private var shownText: String {
    guard let loaded = page.document?.loaded else { return "" }
    let dom = loaded.tree.dom
    let body = dom.descendants(of: loaded.document).first { dom.localName(of: $0) == "body" }
    let text = body.flatMap { dom.textContent(of: $0) } ?? ""
    return text.split(whereSeparator: \.isWhitespace).joined(separator: " ")
  }

  private var order: String? {
    guard let loaded = page.document?.loaded else { return nil }
    let dom = loaded.tree.dom
    return dom.descendants(of: loaded.document).lazy
      .compactMap { dom.attribute("data-order", of: $0) }.first
  }

  @Test func whatAPageBuildsWhenItIsReadyIsShownBeforeItsSlowImage() async throws {
    load("load-events.html")
    try await wait { page.rendered != nil }

    #expect(shownText == "Built when the document was ready.")
    #expect(page.isLoading)
    #expect(order == "script:loading DOMContentLoaded:interactive")
  }

  @Test func loadFiresOnceTheImageHasLanded() async throws {
    load("load-events.html")
    try await wait { shownText.hasSuffix("Built when the page had loaded.") }

    #expect(!page.isLoading)
    #expect(
      order == "script:loading DOMContentLoaded:interactive load:complete")
    #expect(page.rendered?.images.count == 1)
  }

  @Test func loadFiresAtOnceWhenThereIsNothingToWaitFor() async throws {
    load("load-events-without-images.html")
    try await wait { shownText == "Loaded." }
  }

  @Test func aStoppedPageGetsNoLoad() async throws {
    load("load-events-hanging.html")
    try await wait { page.rendered != nil && !page.isNavigating }
    page.stopLoading()
    try await Task.sleep(for: .milliseconds(50))

    #expect(!page.isLoading)
    #expect(shownText.hasPrefix("Before."))
  }
}
