import CoreGraphics
import Foundation

/// A dashed or dotted side's pattern, fitted to the side so that it starts
/// and ends whole, as browsers draw it.
///
/// CSS leaves the proportions to the browser (CSS Backgrounds 3, section
/// 3.2). Browsers draw a dashed side with a whole dash at each end and
/// dotted with a whole dot at each end, stretching the gaps (or, when the
/// side is short, using fewer of them) to fit. Here dashes are three times
/// the side's width and the gaps start out as long, and dots are as wide
/// as the side with gaps as long as a dot; the gaps then take up what is
/// left. The pattern is stroked from the middle of the side outward on two
/// paths (`BorderSideLine`), so `phase` puts a dash or dot, or the middle
/// of a gap, at the middle.
struct BorderPattern {
  /// The stroke's dash lengths: on, off.
  let lengths: [CGFloat]

  /// How far into the pattern the stroke starts, at the middle of the side.
  let phase: CGFloat

  /// A dashed pattern for a side `length` long and `width` wide.
  static func dashed(length: Double, width: Double) -> Self {
    let dash = 3 * width
    guard length > 2 * dash, dash > 0 else {
      // Too short for two dashes and a gap: one dash, the whole side.
      return Self(lengths: [length, length], phase: length / 2)
    }
    // n dashes and n - 1 gaps, gaps about as long as dashes.
    let count = max(2, ((length + dash) / (2 * dash)).rounded())
    let gap = (length - count * dash) / (count - 1)
    let middleIsDash = Int(count) % 2 == 1
    return Self(
      lengths: [dash, gap], phase: middleIsDash ? dash / 2 : dash + gap / 2)
  }

  /// A dotted pattern for a side `length` long and `width` wide: round
  /// dots `width` across, their centers spread evenly from a dot at one
  /// end to a dot at the other.
  static func dotted(length: Double, width: Double) -> Self {
    let span = length - width
    guard width > 0, span > 2 * width else {
      // Room for at most two dots: one at each end.
      let spacing = max(span, width)
      return Self(lengths: [0, spacing], phase: spacing / 2)
    }
    let count = max(2, (span / (2 * width)).rounded() + 1)
    let spacing = span / (count - 1)
    let middleIsDot = Int(count) % 2 == 1
    return Self(lengths: [0, spacing], phase: middleIsDot ? 0 : spacing / 2)
  }

  /// How long a side is along the middle of its band, as far as the
  /// joins cut it: its straight part and half of each corner's curve.
  static func length(straight: Double, firstCorner: CGSize, secondCorner: CGSize) -> Double {
    straight + quarterEllipse(firstCorner) / 2 + quarterEllipse(secondCorner) / 2
  }

  /// A quarter of an ellipse's perimeter, by Ramanujan's approximation.
  private static func quarterEllipse(_ radii: CGSize) -> Double {
    let horizontal = Double(radii.width)
    let vertical = Double(radii.height)
    guard horizontal > 0, vertical > 0 else { return 0 }
    let sum = horizontal + vertical
    let product = (3 * horizontal + vertical) * (horizontal + 3 * vertical)
    return .pi * (3 * sum - product.squareRoot()) / 4
  }
}
