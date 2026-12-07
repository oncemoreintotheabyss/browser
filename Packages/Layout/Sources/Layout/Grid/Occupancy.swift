/// Which cells of the grid items take, for auto-placement, on the flow's
/// major and minor axes. The minor axis has a fixed number of tracks; the
/// major axis grows as items go further along it.
struct Occupancy {
  let minorCount: Int
  private var taken: Set<Int> = []
  private(set) var majorCount = 0

  init(minorCount: Int) {
    self.minorCount = minorCount
  }

  mutating func occupy(major: Range<Int>, minor: Range<Int>) {
    for majorIndex in major {
      for minorIndex in minor { taken.insert(majorIndex * Self.stride + minorIndex) }
    }
    majorCount = max(majorCount, major.upperBound)
  }

  func isFree(major: Range<Int>, minor: Range<Int>) -> Bool {
    major.allSatisfy { majorIndex in
      minor.allSatisfy { !taken.contains(majorIndex * Self.stride + $0) }
    }
  }

  /// The first free minor range of `span` tracks on `major`, from `start`;
  /// past the end when there is none.
  func firstFreeMinor(major: Range<Int>, span: Int, from start: Int) -> Range<Int> {
    var minor = start
    while minor + span <= max(minorCount, span),
      !isFree(major: major, minor: minor..<(minor + span))
    {
      minor += 1
    }
    return minor..<(minor + span)
  }

  /// The next free area for an item, from `cursor`, which moves past it:
  /// along the minor axis, then on to the next major track. An item with a
  /// definite minor position looks only there.
  func nextFree(span: (major: Span, minor: Span), from cursor: inout (major: Int, minor: Int))
    -> (major: Range<Int>, minor: Range<Int>)
  {
    let majorCount = span.major.count
    if let minor = span.minor.range {
      if minor.lowerBound < cursor.minor { cursor.major += 1 }
      while !isFree(major: cursor.major..<(cursor.major + majorCount), minor: minor) {
        cursor.major += 1
      }
      cursor.minor = minor.upperBound
      return (cursor.major..<(cursor.major + majorCount), minor)
    }
    let minorCount = min(span.minor.count, max(self.minorCount, span.minor.count))
    while true {
      if cursor.minor + minorCount > max(self.minorCount, minorCount) {
        cursor = (cursor.major + 1, 0)
        continue
      }
      let major = cursor.major..<(cursor.major + majorCount)
      let minor = cursor.minor..<(cursor.minor + minorCount)
      if isFree(major: major, minor: minor) {
        cursor.minor = minor.upperBound
        return (major, minor)
      }
      cursor.minor += 1
    }
  }

  /// How far apart major tracks are in `taken`: more minor tracks than any
  /// grid has.
  private static let stride = 100_000
}
