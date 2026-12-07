import DisplayList
import StyleOutput

/// The size one background image is drawn at.
///
/// [CSS Backgrounds 3, section 2.9](https://drafts.csswg.org/css-backgrounds-3/#background-size):
/// `contain` and `cover` scale the image, keeping its ratio, to the largest
/// size that fits in the positioning area or the smallest that covers it;
/// lengths and percentages (of the area) set a dimension, `auto` takes the
/// other one through the image's ratio, and `auto auto` is the natural
/// size. With `round`, "the UA must scale the image in that dimension (or
/// both dimensions) so that it fits a whole number of times in the
/// background positioning area"; an `auto` other dimension keeps the ratio.
struct BackgroundTileSize {
  let size: Size

  init(size: BackgroundSize, repeatStyle: BackgroundRepeat, natural: Size, area: Size) {
    guard natural.width > 0, natural.height > 0 else {
      self.size = .zero
      return
    }
    let ratio = natural.width / natural.height
    var width: Double
    var height: Double
    var autoWidth = false
    var autoHeight = false
    switch size {
    case .contain, .cover:
      let scales = [area.width / natural.width, area.height / natural.height]
      let scale = (size == .cover ? scales.max() : scales.min()) ?? 1
      width = natural.width * scale
      height = natural.height * scale
    case .explicit(let specifiedWidth, let specifiedHeight):
      let resolvedWidth = specifiedWidth.lengthPercentage?.resolved(against: area.width)
      let resolvedHeight = specifiedHeight.lengthPercentage?.resolved(against: area.height)
      autoWidth = resolvedWidth == nil
      autoHeight = resolvedHeight == nil
      width = resolvedWidth ?? resolvedHeight.map { $0 * ratio } ?? natural.width
      height = resolvedHeight ?? resolvedWidth.map { $0 / ratio } ?? natural.height
    }
    if repeatStyle.horizontal == .round, width > 0, area.width > 0 {
      let rounded = area.width / max(1, (area.width / width).rounded())
      if autoHeight, repeatStyle.vertical != .round { height = rounded / ratio }
      width = rounded
    }
    if repeatStyle.vertical == .round, height > 0, area.height > 0 {
      let rounded = area.height / max(1, (area.height / height).rounded())
      if autoWidth, repeatStyle.horizontal != .round { width = rounded * ratio }
      height = rounded
    }
    self.size = Size(width: max(0, width), height: max(0, height))
  }
}
