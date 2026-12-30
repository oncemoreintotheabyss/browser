import DisplayList
import Foundation

/// A path a box is moved along, as line and Bézier segments whose lengths
/// are known.
///
/// [Motion Path 1, section 2.2.1](https://drafts.csswg.org/motion-1/#calculating-the-computed-distance-along-a-path)
struct MotionPath {
  /// Where the path is at some distance along it, and which way it goes.
  struct Position {
    var point: Point

    /// Clockwise from rightward, in degrees.
    var degrees: Double
  }

  /// Where the first command puts the path: all there is of a path of no length.
  var start = Point.zero

  /// What is drawn, in order; moving to another subpath adds nothing.
  var segments: [MotionSegment] = []

  /// Whether the last command closes the path: "Offset paths … are closed
  /// loops only if the final command in the path list is a closepath command".
  var isClosed = false

  /// What rounding can make of the length of a path that goes nowhere, such
  /// as a circle with no radius.
  private static let noLength = 1e-6

  var length: Double { segments.reduce(0) { $0 + $1.length } }

  /// The position `distance` pixels along the path, clamped to its ends
  /// or, on a closed one, going around it.
  func position(at distance: Double) -> Position {
    let length = length
    guard length > Self.noLength, let last = segments.last else {
      return Position(point: start, degrees: 0)
    }
    var remaining = min(max(distance, 0), length)
    if isClosed {
      let around = distance.truncatingRemainder(dividingBy: length)
      remaining = around < 0 ? around + length : around
    }
    for segment in segments where segment.length > Self.noLength {
      if remaining < segment.length { return segment.position(at: remaining) }
      remaining -= segment.length
    }
    return last.position(at: last.length)
  }
}
