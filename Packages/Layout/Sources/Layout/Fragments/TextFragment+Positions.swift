extension TextFragment {
  /// Whether the text reads right to left: its bidi level is odd.
  public var isRightToLeft: Bool { bidiLevel % 2 == 1 }

  /// The offsets into the text node's text that this fragment covers.
  public var sourceRange: Range<Int> {
    let start = sourceOffsets.first ?? 0
    return start..<max(start, sourceOffsets.last ?? start)
  }

  /// The offset into the text node's text of the caret position nearest
  /// `horizontal`, a distance from `rectangle`'s left edge. A point left of
  /// the text gives its left end (its start, or its end when it reads right
  /// to left), and one right of it the other end.
  public func sourceOffset(nearestTo horizontal: Double) -> Int {
    guard
      let nearest = caretPositions.indices.min(by: { first, second in
        abs(caretPositions[first] - horizontal) < abs(caretPositions[second] - horizontal)
      })
    else { return sourceRange.lowerBound }
    return sourceOffsets[nearest]
  }

  /// The left and right edges, from `rectangle`'s left edge, of the part of
  /// the text that stands for `range` of the text node's text, or nil when
  /// none of it does. In right-to-left text the part is still one stretch:
  /// a fragment is one run at one level. A code unit is in the part when
  /// what it stands for overlaps `range`: a collapsed space is selected
  /// with any of the spaces it stands for, and every letter that one became
  /// (`text-transform` writes ß as SS) with that one.
  public func horizontalExtent(ofSource range: Range<Int>) -> ClosedRange<Double>? {
    let covered = sourceOffsets.indices.dropLast().filter { index in
      let start = sourceOffsets[index]
      let end = sourceOffsets[(index + 1)...].first { $0 > start } ?? start
      return start < range.upperBound && end > range.lowerBound
    }
    guard let first = covered.first, let last = covered.last else { return nil }
    let edges = [first, last + 1].map { caretPositions[$0] }
    return (edges.min() ?? 0)...(edges.max() ?? 0)
  }
}
