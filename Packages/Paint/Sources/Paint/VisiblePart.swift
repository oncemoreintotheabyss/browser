import DisplayList
import Layout

/// The part of a line that `text-overflow` leaves visible, across the page.
///
/// [CSS Overflow 4, section 4.1](https://drafts.csswg.org/css-overflow-4/#text-overflow)
/// hides characters and atomic inline-level boxes whole, so its edges fall
/// between two of them.
struct VisiblePart {
  var left = -Double.infinity
  var right = Double.infinity
  let lineTop: Double

  /// What is lost in adding up widths.
  private static let tolerance = 0.01

  /// The visible part of a line at `lineOrigin`, or nil when nothing of it is
  /// hidden.
  init?(of line: LineFragment, at lineOrigin: Point) {
    guard let truncation = line.truncation else { return nil }
    lineTop = lineOrigin.y
    if let left = truncation.left { self.left = lineOrigin.x + left }
    if let right = truncation.right { self.right = lineOrigin.x + right }
  }

  /// Whether nothing between two edges is hidden.
  func showsAll(from left: Double, to right: Double) -> Bool {
    left >= self.left - Self.tolerance && right <= self.right + Self.tolerance
  }

  /// Whether everything between two edges is hidden.
  func hidesAll(from left: Double, to right: Double) -> Bool {
    right <= self.left + Self.tolerance || left >= self.right - Self.tolerance
  }

  /// The characters of `text` that show, as UTF-16 offsets into it, its left
  /// edge being at `left`. They follow each other, since a fragment reads in
  /// one direction.
  func characters(of text: TextFragment, at left: Double) -> Range<Int> {
    var start = 0
    var shown: Range<Int>?
    for character in text.text {
      let end = start + character.utf16.count
      let edges = [text.caretPositions[start], text.caretPositions[end]].map { left + $0 }
      if showsAll(from: min(edges[0], edges[1]), to: max(edges[0], edges[1])) {
        shown = (shown?.lowerBound ?? start)..<end
      }
      start = end
    }
    return shown ?? 0..<0
  }

  /// Pushes a clip to this part, which leaves the sides where nothing is
  /// hidden and the line's top and bottom open. It is not snapped to pixels:
  /// it falls between two characters.
  var clip: Command {
    let left = max(self.left, -OverflowClip.unclippedExtent)
    let right = min(self.right, OverflowClip.unclippedExtent)
    return .pushClip(
      rectangle: Rectangle(
        left: left,
        top: lineTop - OverflowClip.unclippedExtent,
        width: max(right - left, 0),
        height: 2 * OverflowClip.unclippedExtent))
  }
}
