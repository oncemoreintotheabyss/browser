import CoreGraphics
import DisplayList

extension BandImageCache {
  /// Draws the bands ahead of `key`'s, in the direction the page is
  /// scrolling, so they are ready when they come into view. `decodedImages`
  /// are the page's images, as for `draw`.
  func drawAhead(
    of key: BandKey, in bands: PageBands, decodedImages: [ImageIdentifier: CGImage] = [:]
  ) async {
    for band in bandsAhead.bands(afterShowing: key.band, of: bands.count) {
      let next = BandKey(rendering: key.rendering, band: band, scale: key.scale)
      await draw(
        next, displayList: bands.displayList(ofBand: band), size: bands.size(ofBand: band),
        decodedImages: decodedImages)
    }
  }
}
