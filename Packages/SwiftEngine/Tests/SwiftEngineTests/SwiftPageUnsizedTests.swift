import DisplayList
import Foundation
import Testing
import Typesetting

@testable import SwiftEngine

/// A page that loads before its content view has said how big it is, as a
/// restored tab does: it renders nothing until the size arrives, and then
/// renders once, at that size.
@MainActor
@Suite struct SwiftPageUnsizedTests {
  private let page = SwiftPage(
    fetcher: DocumentFetcher(transport: FixtureTransport()),
    textMeasurer: FixedWidthTextMeasurer()
  )

  private func url(_ name: String) -> URL {
    URL(string: FixtureTransport.url(name).serialized)!
  }

  @Test func loadsWithoutRenderingUntilItsViewIsSized() async throws {
    page.load(url("first.html"))
    try await wait { !page.isLoading }
    #expect(page.title == "The first page")
    #expect(page.currentURL == url("first.html"))
    #expect(page.rendered == nil)
  }

  @Test func rendersOnceAtTheSizeItsViewGives() async throws {
    page.load(url("first.html"))
    try await wait { !page.isLoading }
    page.viewportDidChange(to: Size(width: 320, height: 200), scale: 1)
    try await wait { page.rendered != nil }
    #expect(page.rendered?.contentSize.width == 320)
    #expect(page.renderer.shownCount == 1)
  }

  @Test func scrollsToItsFragmentOnceRendered() async throws {
    page.load(url("anchors.html#middle"))
    try await wait { !page.isLoading }
    #expect(page.scrollRequest == nil)
    page.viewportDidChange(to: Size(width: 800, height: 600), scale: 1)
    try await wait { page.rendered != nil }
    #expect(page.scrollRequest?.position == 1120)
  }
}
