import CoreGraphics
import DisplayList
import SwiftUI

/// One band of a page: its kept picture, or, while the picture is drawn off the main actor,
/// the last rendering's picture of the band, or nothing at the band's size.
struct BandView: View {
  let key: BandKey
  let displayList: DisplayList
  let size: DisplayList::Size

  /// The page's decoded images, which the band's `drawImage` commands name.
  let decodedImages: [ImageIdentifier: CGImage]

  let images: BandImageCache

  /// Draws the bands ahead of this one once its own picture is drawn.
  var drawAhead: () async -> Void = {}

  var body: some View {
    ZStack {
      if let image = images.picture(for: key, size: size) {
        Image(decorative: image, scale: key.scale)
      }
    }
    .frame(width: size.width, height: size.height)
    .task(id: key) {
      await images.draw(key, displayList: displayList, size: size, decodedImages: decodedImages)
      await drawAhead()
    }
  }
}
