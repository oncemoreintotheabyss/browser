import DisplayList
import StyleOutput

/// What one background layer draws: a loaded image, or a gradient.
///
/// A gradient has no natural size: [CSS Images 3, section 5.2](https://drafts.csswg.org/css-images-3/#default-sizing)
/// sizes it to the background positioning area by default, which is what
/// treating the area as its natural size gives for every `background-size`.
enum LayerSource {
  case image(identifier: UInt64, natural: Size, pixels: Size)
  case gradient(ImageGradient, area: Size)

  /// The layer's source, or nil when it draws nothing (`none`, or an image
  /// that was not loaded or has no size). `zoom` is the element's effective
  /// zoom, which multiplies an image's natural size (CSS Viewport 1,
  /// section 4).
  init?(_ image: BackgroundImage, in tree: StyledTree, area: Size, zoom: Double) {
    switch image {
    case .none:
      return nil
    case .gradient(let gradient):
      self = .gradient(gradient, area: area)
    case .url(let reference):
      guard let content = tree.image(for: reference)?.scaled(by: zoom),
        let identifier = content.image,
        let width = content.naturalWidth, let height = content.naturalHeight
      else { return nil }
      self = .image(
        identifier: identifier,
        natural: Size(width: width, height: height),
        pixels: Size(
          width: content.pixelWidth ?? width, height: content.pixelHeight ?? height))
    }
  }

  var natural: Size {
    switch self {
    case .image(_, let natural, _): natural
    case .gradient(_, let area): area
    }
  }

  /// The command that draws one copy into `tile`.
  func command(drawing tile: Rectangle, _ currentColor: AbsoluteColor) -> Command {
    switch self {
    case .image(let identifier, _, let pixels):
      .drawImage(
        image: ImageIdentifier(rawValue: identifier),
        source: Rectangle(origin: .zero, size: pixels),
        destination: tile)
    case .gradient(let gradient, _):
      .fillGradient(
        rectangle: tile,
        gradient: GradientGeometry(box: tile, currentColor: currentColor).gradient(gradient))
    }
  }
}
