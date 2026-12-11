import CoreGraphics
import DisplayList
import Foundation
import Testing
import Typesetting

@testable import SwiftEngine

/// Band pictures of `tall.html` (navy, 2,030 pixels tall in an 800 by 600
/// viewport, so two bands), drawn off the main actor and kept.
@MainActor
@Suite struct BandImageCacheTests {
  private func bands() async throws -> PageBands {
    let page = RenderedPage(
      document: try await FixtureTransport.document("tall.html"),
      viewport: Size(width: 800, height: 600),
      scale: 1,
      textMeasurer: FixedWidthTextMeasurer()
    )
    return PageBands(displayList: page.displayList, contentSize: page.contentSize)
  }

  private func draw(
    _ band: Int, of bands: PageBands, into cache: BandImageCache, rendering: Int = 1
  )
    async
  {
    await cache.draw(
      BandKey(rendering: rendering, band: band, scale: 2),
      displayList: bands.displayList(ofBand: band),
      size: bands.size(ofBand: band)
    )
  }

  @Test func aBandIsDrawnAtItsScaleAndKept() async throws {
    let bands = try await bands()
    let cache = BandImageCache()
    cache.show(rendering: 1)
    await draw(1, of: bands, into: cache)
    let image = try #require(cache.images[BandKey(rendering: 1, band: 1, scale: 2)])
    // The second band is the last 1,006 pixels: 2,012 device pixels at 2x.
    #expect(image.width == 1600 && image.height == 2012)
    await draw(1, of: bands, into: cache)
    #expect(cache.drawCount == 1)
  }

  @Test func aLaterBandDrawsThePageBelowTheFirst() async throws {
    let bands = try await bands()
    let cache = BandImageCache()
    cache.show(rendering: 1)
    await draw(1, of: bands, into: cache)
    let image = try #require(cache.images[BandKey(rendering: 1, band: 1, scale: 2)])
    let bitmap = try #require(image.dataProvider?.data as Data?)
    // Navy, opaque, in the top left corner.
    #expect(Array(bitmap.prefix(4)) == [0, 0, 128, 255])
  }

  @Test func aNewRenderingDropsTheOldPictures() async throws {
    let bands = try await bands()
    let cache = BandImageCache()
    cache.show(rendering: 1)
    await draw(0, of: bands, into: cache)
    cache.show(rendering: 2)
    #expect(cache.images.isEmpty)
    await draw(0, of: bands, into: cache, rendering: 1)
    #expect(cache.images.isEmpty)
  }

  /// A band of a new rendering shows the old picture until its own is drawn, so redrawing the
  /// page as images land does not blank it.
  @Test func anOldPictureStandsInUntilTheNewOneIsDrawn() async throws {
    let bands = try await bands()
    let cache = BandImageCache()
    cache.show(rendering: 1)
    await draw(0, of: bands, into: cache)
    let old = try #require(cache.images[BandKey(rendering: 1, band: 0, scale: 2)])
    let key = BandKey(rendering: 2, band: 0, scale: 2)

    cache.show(rendering: 2)
    #expect(cache.picture(for: key, size: bands.size(ofBand: 0)) === old)

    await draw(0, of: bands, into: cache, rendering: 2)
    let new = try #require(cache.images[key])
    #expect(cache.picture(for: key, size: bands.size(ofBand: 0)) === new)
    #expect(cache.standIns.isEmpty)
  }

  /// After a resize the old picture is the wrong size for the band, and is not shown.
  @Test func aPictureOfAnotherSizeDoesNotStandIn() async throws {
    let bands = try await bands()
    let cache = BandImageCache()
    cache.show(rendering: 1)
    await draw(0, of: bands, into: cache)

    cache.show(rendering: 2)
    let narrower = Size(width: 600, height: bands.size(ofBand: 0).height)
    #expect(cache.picture(for: BandKey(rendering: 2, band: 0, scale: 2), size: narrower) == nil)
  }

  @Test func theLeastRecentlyUsedPictureGoesFirst() async throws {
    let bands = try await bands()
    let cache = BandImageCache(capacity: 1)
    cache.show(rendering: 1)
    await draw(0, of: bands, into: cache)
    await draw(1, of: bands, into: cache)
    #expect(Set(cache.images.keys.map(\.band)) == [1])
  }
}
