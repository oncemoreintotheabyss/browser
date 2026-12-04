/// A set of character values, as sorted, disjoint, non-adjacent ranges.
struct CodePointSet: Sendable, Hashable {
  /// The ranges, in ascending order, with a gap between each two.
  private(set) var ranges: [ClosedRange<UInt32>]

  init() {
    ranges = []
  }

  /// The set of the given ranges, which may overlap and come in any order.
  init(_ ranges: some Sequence<ClosedRange<UInt32>>) {
    self.ranges = Self.normalized(Array(ranges))
  }

  /// The set of the given values.
  init(values: some Sequence<UInt32>) {
    self.init(values.map { $0...$0 })
  }

  var isEmpty: Bool { ranges.isEmpty }

  /// Whether `value` is in the set, by binary search.
  func contains(_ value: UInt32) -> Bool {
    var low = 0
    var high = ranges.count
    while low < high {
      let middle = (low + high) / 2
      if ranges[middle].upperBound < value {
        low = middle + 1
      } else if ranges[middle].lowerBound > value {
        high = middle
      } else {
        return true
      }
    }
    return false
  }

  /// Every value in the set. Only for small sets.
  var values: [UInt32] { ranges.flatMap { Array($0) } }

  func union(_ other: CodePointSet) -> CodePointSet {
    CodePointSet(ranges + other.ranges)
  }

  /// The values of this set within `0...maximum` that are not in it.
  func complement(maximum: UInt32) -> CodePointSet {
    var result: [ClosedRange<UInt32>] = []
    var next: UInt32 = 0
    for range in ranges {
      guard range.lowerBound <= maximum else { break }
      if range.lowerBound > next { result.append(next...(range.lowerBound - 1)) }
      guard range.upperBound < maximum else { return CodePointSet(normalizedRanges: result) }
      next = range.upperBound + 1
    }
    result.append(next...maximum)
    return CodePointSet(normalizedRanges: result)
  }

  func intersection(_ other: CodePointSet) -> CodePointSet {
    var result: [ClosedRange<UInt32>] = []
    var index = 0
    var otherIndex = 0
    while index < ranges.count && otherIndex < other.ranges.count {
      let range = ranges[index]
      let otherRange = other.ranges[otherIndex]
      let lower = max(range.lowerBound, otherRange.lowerBound)
      let upper = min(range.upperBound, otherRange.upperBound)
      if lower <= upper { result.append(lower...upper) }
      if range.upperBound < otherRange.upperBound {
        index += 1
      } else {
        otherIndex += 1
      }
    }
    return CodePointSet(normalizedRanges: result)
  }

  func subtracting(_ other: CodePointSet) -> CodePointSet {
    guard let last = ranges.last else { return self }
    return intersection(other.complement(maximum: last.upperBound))
  }

  private init(normalizedRanges: [ClosedRange<UInt32>]) {
    ranges = normalizedRanges
  }

  private static func normalized(_ ranges: [ClosedRange<UInt32>]) -> [ClosedRange<UInt32>] {
    var result: [ClosedRange<UInt32>] = []
    for range in ranges.sorted(by: { $0.lowerBound < $1.lowerBound }) {
      if let last = result.last, range.lowerBound <= last.upperBound &+ 1,
        last.upperBound != .max
      {
        result[result.count - 1] = last.lowerBound...max(last.upperBound, range.upperBound)
      } else {
        result.append(range)
      }
    }
    return result
  }
}
