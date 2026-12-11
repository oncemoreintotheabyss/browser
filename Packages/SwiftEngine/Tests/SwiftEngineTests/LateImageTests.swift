import DisplayList
import Foundation
import Testing
import Typesetting

@testable import SwiftEngine

/// A page does not wait for its images: it is shown once its stylesheets are in, with its images
/// sized by their attributes and empty, and shown again as they arrive. The stylesheet time
/// limit is far off, so the page is shown because it does not wait for images, not because the
/// limit ran out.
@MainActor
@Suite struct LateImageTests {
  private let page = SwiftPage(
    fetcher: DocumentFetcher(transport: FixtureTransport()),
    textMeasurer: FixedWidthTextMeasurer(),
    stylesheetTimeLimit: .seconds(60)
  )

  init() {
    page.viewportDidChange(to: Size(width: 800, height: 600), scale: 1)
  }

  @Test func aPageIsShownBeforeItsImagesArrive() async throws {
    page.load(URL(string: FixtureTransport.url("hanging-image.html").serialized)!)
    try await wait { page.rendered != nil }

    #expect(page.rendered?.images.isEmpty == true)
    #expect(page.isLoading)
    page.stopLoading()
  }

  @Test func thePageIsShownAgainWhenAnImageArrives() async throws {
    page.load(URL(string: FixtureTransport.url("slow-image.html").serialized)!)
    try await wait { !page.isLoading }

    #expect(page.rendered?.images.count == 1)
    #expect(page.estimatedProgress == 1)
  }
}
