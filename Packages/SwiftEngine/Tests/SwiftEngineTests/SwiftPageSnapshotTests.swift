import CoreGraphics
import DisplayList
import EngineInterface
import Foundation
import Testing
import Typesetting

@testable import SwiftEngine

/// Snapshots of a Swift page, drawn from its display list whether or not
/// it is on screen.
@MainActor
@Suite struct SwiftPageSnapshotTests {
  private let page = SwiftPage(
    fetcher: DocumentFetcher(transport: FixtureTransport()),
    textMeasurer: FixedWidthTextMeasurer()
  )

  @Test func aPageWithNothingLoadedHasNoSnapshot() async {
    let snapshot = await page.snapshot(of: CGRect(x: 0, y: 0, width: 800, height: 600), width: 400)

    #expect(snapshot == nil)
  }

  @Test func aLoadedPageSnapshotIsAsWideAsAskedInTheRegionsProportions() async throws {
    page.viewportDidChange(to: Size(width: 800, height: 600), scale: 2)
    page.load(URL(string: FixtureTransport.url("tall.html").serialized)!)
    try await wait { !page.isLoading && page.rendered != nil }

    let snapshot = await page.snapshot(
      of: CGRect(x: 0, y: 100, width: 800, height: 600), width: 400)

    #expect(snapshot?.width == 400)
    #expect(snapshot?.height == 300)
  }
}
