import CoreGraphics
import DOM
import DisplayList
import StyleOutput

/// The images of a document's `img` and `object` elements, fetched and
/// decoded before it is rendered: what each element shows, and the decoded
/// images by the numbers the styled tree names them with, for Raster.
struct PageImages: Sendable {
  /// What each `img` and `object` element shows. An element not here has
  /// not loaded, or its resource is not an image.
  var contents: [NodeID: ReplacedContent] = [:]

  /// The decoded images, by `ReplacedContent.image`.
  var decoded: [ImageIdentifier: CGImage] = [:]

  /// What `element` shows: its image, or nothing yet.
  func content(of element: NodeID) -> ReplacedContent {
    contents[element] ?? ReplacedContent()
  }
}
