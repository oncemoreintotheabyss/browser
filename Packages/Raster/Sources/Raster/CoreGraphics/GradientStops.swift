import CoreGraphics
import DisplayList

/// A gradient's stops made ready for CoreGraphics: offsets clamped to
/// `[0, 1]` and kept in order, and, between two stops whose alphas
/// differ, ``substeps`` more stops on the premultiplied path between them.
struct GradientStops {
  /// How many stops are added between two stops whose alphas differ.
  static let substeps = 16

  let stops: [GradientStop]

  init(_ given: [GradientStop]) {
    var stops: [GradientStop] = []
    var previousOffset = 0.0
    for stop in given {
      let offset = max(previousOffset, min(1, max(0, stop.offset)))
      previousOffset = offset
      let current = GradientStop(offset: offset, color: stop.color)
      if let last = stops.last, last.color.alpha != current.color.alpha, last.offset < offset {
        stops += Self.premultipliedSteps(from: last, to: current)
      }
      stops.append(current)
    }
    self.stops = stops
  }

  var coreGraphicsGradient: CGGradient? {
    CGGradient(
      colorsSpace: CGColorSpace(name: CGColorSpace.sRGB),
      colors: stops.map(\.color.coreGraphicsColor) as CFArray,
      locations: stops.map { CGFloat($0.offset) }
    )
  }

  /// The stops strictly between `start` and `end` on the way that
  /// interpolates premultiplied components.
  private static func premultipliedSteps(from start: GradientStop, to end: GradientStop)
    -> [GradientStop]
  {
    (1..<substeps).map { step in
      let fraction = Double(step) / Double(substeps)
      let alpha = start.color.alpha + (end.color.alpha - start.color.alpha) * fraction
      func channel(_ first: Double, _ second: Double) -> Double {
        let premultiplied =
          first * start.color.alpha + (second * end.color.alpha - first * start.color.alpha)
          * fraction
        return alpha > 0 ? premultiplied / alpha : 0
      }
      return GradientStop(
        offset: start.offset + (end.offset - start.offset) * fraction,
        color: Color(
          red: channel(start.color.red, end.color.red),
          green: channel(start.color.green, end.color.green),
          blue: channel(start.color.blue, end.color.blue),
          alpha: alpha)
      )
    }
  }
}
