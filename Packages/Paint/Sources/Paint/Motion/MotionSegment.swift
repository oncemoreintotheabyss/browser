import DisplayList
import Foundation

/// A cubic Bézier segment of a ``MotionPath``; a line is one whose control
/// points are on it. Its length is that of a hundred chords, and a distance
/// along it is found among those.
struct MotionSegment {
  let start: Point
  let first: Point
  let second: Point
  let end: Point

  /// The length from the start to each of the points that end a chord.
  private let lengths: [Double]

  private static let chords = 100

  init(from start: Point, _ first: Point, _ second: Point, to end: Point) {
    self.start = start
    self.first = first
    self.second = second
    self.end = end
    var lengths = [0.0]
    var previous = start
    for index in 1...Self.chords {
      let fraction = Double(index) / Double(Self.chords)
      let point = Self.point(at: fraction, start, first, second, end)
      lengths.append(lengths[index - 1] + hypot(point.x - previous.x, point.y - previous.y))
      previous = point
    }
    self.lengths = lengths
  }

  /// A straight line.
  init(from start: Point, to end: Point) {
    func between(_ fraction: Double) -> Point {
      Point(
        x: start.x + (end.x - start.x) * fraction, y: start.y + (end.y - start.y) * fraction)
    }
    self.init(from: start, between(1 / 3), between(2 / 3), to: end)
  }

  var length: Double { lengths[Self.chords] }

  func position(at distance: Double) -> MotionPath.Position {
    let index = lengths.firstIndex { $0 >= distance } ?? Self.chords
    guard index > 0 else { return position(atFraction: 0) }
    let chord = lengths[index] - lengths[index - 1]
    let within = chord > 0 ? min(1, (distance - lengths[index - 1]) / chord) : 0
    return position(atFraction: (Double(index - 1) + within) / Double(Self.chords))
  }

  private func position(atFraction fraction: Double) -> MotionPath.Position {
    MotionPath.Position(
      point: Self.point(at: fraction, start, first, second, end),
      degrees: direction(at: fraction) * 180 / .pi)
  }

  /// The angle of the tangent, or where a control point coincides with an
  /// end, of the line towards the next point that does not.
  private func direction(at fraction: Double) -> Double {
    let rest = 1 - fraction
    let across =
      rest * rest * (first.x - start.x) + 2 * rest * fraction * (second.x - first.x)
      + fraction * fraction * (end.x - second.x)
    let down =
      rest * rest * (first.y - start.y) + 2 * rest * fraction * (second.y - first.y)
      + fraction * fraction * (end.y - second.y)
    guard hypot(across, down) < 1e-9 else { return atan2(down, across) }
    let near = Self.point(at: max(0, fraction - 0.001), start, first, second, end)
    let far = Self.point(at: min(1, fraction + 0.001), start, first, second, end)
    return atan2(far.y - near.y, far.x - near.x)
  }

  private static func point(
    at fraction: Double, _ start: Point, _ first: Point, _ second: Point, _ end: Point
  ) -> Point {
    let rest = 1 - fraction
    let weights = (
      start: rest * rest * rest, first: 3 * rest * rest * fraction,
      controls: (second: 3 * rest * fraction * fraction, end: fraction * fraction * fraction)
    )
    func blend(_ coordinate: KeyPath<Point, Double>) -> Double {
      weights.start * start[keyPath: coordinate] + weights.first * first[keyPath: coordinate]
        + weights.controls.second * second[keyPath: coordinate]
        + weights.controls.end * end[keyPath: coordinate]
    }
    return Point(x: blend(\.x), y: blend(\.y))
  }
}
