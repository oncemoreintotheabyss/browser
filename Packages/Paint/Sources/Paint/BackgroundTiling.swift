import DisplayList
import StyleOutput

/// Where the copies of one background image go.
///
/// [CSS Backgrounds 3, section 2.6](https://drafts.csswg.org/css-backgrounds-3/#background-position):
/// a percentage `p` aligns the point `p` across the image with the point
/// `p` across the positioning area, so the offset is `p` of the area's size
/// less the image's. [Section 2.4](https://drafts.csswg.org/css-backgrounds-3/#background-repeat):
/// `repeat` and `round` tile the whole painting area from that first
/// image; `no-repeat` draws it once; `space` repeats it as often as it
/// fits whole in the positioning area, "the first and last images touch
/// the edges of the area", and draws it once, at its position, when it
/// fits fewer than twice.
struct BackgroundTiling {
  /// The background positioning area.
  let area: Rectangle

  /// Where painting may reach.
  let clip: Rectangle

  /// The size of one copy.
  let tile: Size

  let position: BackgroundPosition
  let repeatStyle: BackgroundRepeat

  /// More copies than this along one axis are not drawn, so a tiny tile
  /// in a huge area cannot make a list without end.
  static let maximumPerAxis = 2000

  /// The destination of each copy that meets the clip.
  func tiles() -> [Rectangle] {
    guard tile.width > 0, tile.height > 0, clip.size.width > 0, clip.size.height > 0 else {
      return []
    }
    let lefts = Self.starts(
      along: Axis(
        origin: area.origin.x, extent: area.size.width, length: tile.width,
        offset: position.horizontal, style: repeatStyle.horizontal),
      clip: (clip.origin.x, clip.origin.x + clip.size.width))
    let tops = Self.starts(
      along: Axis(
        origin: area.origin.y, extent: area.size.height, length: tile.height,
        offset: position.vertical, style: repeatStyle.vertical),
      clip: (clip.origin.y, clip.origin.y + clip.size.height))
    return tops.flatMap { top in
      lefts.map { left in Rectangle(left: left, top: top, width: tile.width, height: tile.height) }
    }
  }

  /// One axis of the tiling: the positioning area's start and extent, the
  /// tile's length, its position, and how it repeats.
  private struct Axis {
    var origin: Double
    var extent: Double
    var length: Double
    var offset: LengthPercentage
    var style: BackgroundRepeat.Style
  }

  /// The start of each copy along one axis that meets `clip`.
  private static func starts(along axis: Axis, clip: (low: Double, high: Double)) -> [Double] {
    let (origin, extent, length) = (axis.origin, axis.extent, axis.length)
    let first = origin + axis.offset.resolved(against: extent - length)
    var starts: [Double]
    switch axis.style {
    case .noRepeat:
      starts = [first]
    case .repeat, .round:
      var start = first - ((first - clip.low) / length).rounded(.up) * length
      starts = []
      while start < clip.high, starts.count < Self.maximumPerAxis {
        starts.append(start)
        start += length
      }
    case .space:
      let count = Int((extent / length).rounded(.down))
      guard count >= 2 else { return clipped([first], length: length, clip: clip) }
      let gap = (extent - Double(count) * length) / Double(count - 1)
      starts = (0..<min(count, Self.maximumPerAxis)).map { origin + Double($0) * (length + gap) }
    }
    return clipped(starts, length: length, clip: clip)
  }

  private static func clipped(
    _ starts: [Double], length: Double, clip: (low: Double, high: Double)
  )
    -> [Double]
  {
    starts.filter { $0 < clip.high && $0 + length > clip.low }
  }
}
