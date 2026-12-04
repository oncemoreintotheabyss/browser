/// A paragraph's inline boxes in terms of its scalars: which scalars each
/// box holds, how they nest, and which line each box's edges are on.
///
/// A box's start edge goes with its first scalar and its end edge with its
/// last: CSS Text 3 §5.5, "For soft wrap opportunities before the first or
/// after the last character of a box, the break occurs immediately
/// before/after the box (at its margin edge)". So the start edge is on the
/// line that holds the box's first scalar and the end edge on the line
/// that holds its last, hanging white space and forced breaks included. A
/// box with no scalars has both edges where its first scalar would be;
/// at the end of the paragraph, that is on the last line.
struct InlineBoxTree {
  let boxes: [InlineBox]

  /// The scalars of each box.
  let scalarRanges: [Range<Int>]

  /// For each box, the boxes it is in.
  let ancestors: [Set<Int>]

  /// For each span, the boxes it is in.
  let spanBoxes: [Set<Int>]

  /// The boxes, the most deeply nested first.
  let innermostFirst: [Int]

  /// The number of scalars in the paragraph.
  let scalarCount: Int

  /// Entry `i` is the total width of the edges that go with the scalars
  /// before `i`; the last entry adds the edges at the paragraph's end.
  private let edgeTotals: [Double]

  init(boxes: [InlineBox], text: ParagraphText) {
    let spanCount = text.spanStarts.count - 1
    let spanRanges = boxes.map { $0.spans.clamped(to: 0..<spanCount) }
    self.boxes = boxes
    scalarCount = text.scalars.count
    scalarRanges = spanRanges.map {
      text.spanStarts[$0.lowerBound]..<text.spanStarts[$0.upperBound]
    }
    ancestors = spanRanges.indices.map { box in
      Set(spanRanges.indices.filter { Self.isAncestor($0, of: box, spanRanges: spanRanges) })
    }
    spanBoxes = (0..<spanCount).map { span in
      Set(spanRanges.indices.filter { spanRanges[$0].contains(span) })
    }
    let ancestors = self.ancestors
    innermostFirst = boxes.indices.sorted { ancestors[$0].count > ancestors[$1].count }

    var charges = [Double](repeating: 0, count: scalarCount + 1)
    for (index, box) in boxes.enumerated() {
      charges[scalarRanges[index].lowerBound] += box.startEdge
      charges[Self.endPosition(of: scalarRanges[index])] += box.endEdge
    }
    var totals = [0.0]
    for charge in charges {
      totals.append(totals[totals.count - 1] + charge)
    }
    edgeTotals = totals
  }

  /// The number of boxes a box is in.
  func depth(of box: Int) -> Int {
    ancestors[box].count
  }

  /// Whether a box's start edge is on the line with scalars `line`.
  func startsOnLine(_ box: Int, line: Range<Int>) -> Bool {
    isOnLine(scalarRanges[box].lowerBound, line: line)
  }

  /// Whether a box's end edge is on the line with scalars `line`.
  func endsOnLine(_ box: Int, line: Range<Int>) -> Bool {
    isOnLine(Self.endPosition(of: scalarRanges[box]), line: line)
  }

  /// The width of the edges on the line with scalars `line`.
  func edgeWidth(ofLine line: Range<Int>) -> Double {
    let end = line.upperBound == scalarCount ? scalarCount + 1 : line.upperBound
    return edgeTotals[end] - edgeTotals[line.lowerBound]
  }

  /// The width of the edges that go with a range of scalars, without those
  /// at the paragraph's end.
  func edgeWidth(of range: Range<Int>) -> Double {
    edgeTotals[range.upperBound] - edgeTotals[range.lowerBound]
  }

  private func isOnLine(_ position: Int, line: Range<Int>) -> Bool {
    line.contains(position) || (position == scalarCount && line.upperBound == scalarCount)
  }

  /// The scalar a box's end edge goes with: its last.
  private static func endPosition(of range: Range<Int>) -> Int {
    range.isEmpty ? range.lowerBound : range.upperBound - 1
  }

  /// Whether box `outer` holds box `inner`: its spans include the inner
  /// box's, and if they are the same spans, it is listed first.
  private static func isAncestor(_ outer: Int, of inner: Int, spanRanges: [Range<Int>]) -> Bool {
    guard outer != inner else { return false }

    let outerSpans = spanRanges[outer]
    let innerSpans = spanRanges[inner]
    guard outerSpans.lowerBound <= innerSpans.lowerBound,
      innerSpans.upperBound <= outerSpans.upperBound
    else { return false }
    return outerSpans != innerSpans || outer < inner
  }
}
