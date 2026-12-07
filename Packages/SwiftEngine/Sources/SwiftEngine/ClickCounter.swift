import DisplayList
import Foundation

/// Counts clicks into double- and triple-clicks: a press soon after the
/// last one and near it counts one more, up to three.
///
/// SwiftUI gives a drag gesture no click count, and the system's
/// double-click interval is AppKit's, so the interval is fixed at half a
/// second, the macOS default.
struct ClickCounter: Sendable {
  static let interval: TimeInterval = 0.5

  /// How far, in points, a press may be from the last and still count.
  static let distance = 4.0

  private struct Press {
    let time: Date
    let location: Point
    let count: Int
  }

  private var last: Press?

  /// The count of a press at `location` at `time`: 1, 2, or 3.
  mutating func press(at location: Point, time: Date) -> Int {
    var count = 1
    if let last, time.timeIntervalSince(last.time) < Self.interval,
      abs(location.x - last.location.x) <= Self.distance,
      abs(location.y - last.location.y) <= Self.distance
    {
      count = min(last.count + 1, 3)
    }
    last = Press(time: time, location: location, count: count)
    return count
  }
}
