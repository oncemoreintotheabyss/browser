import DisplayList
import Layout

/// Finds the text position nearest a point of a laid-out page: where a
/// click puts the caret, or a drag moves a selection's focus.
///
/// The line is the one nearest the point vertically, and among lines level
/// with it the nearest horizontally, so a point between lines goes to the
/// nearer one, a point above the page to the first line, and one below it
/// to the last. On the line, the text fragment under the point or nearest
/// it, so a point past the end of a line goes to the end of its last text.
/// In the fragment, the nearest caret position, which Layout gives for
/// right-to-left text too.
struct TextHitTester: Sendable {
  let index: TextLayoutIndex

  func position(at point: Point) -> TextPosition? {
    let line = index.lines.min { first, second in
      distance(from: point, to: first.rectangle) < distance(from: point, to: second.rectangle)
    }
    guard let line else { return nil }
    let text = line.texts.min { first, second in
      horizontalDistance(from: point.x, to: first) < horizontalDistance(from: point.x, to: second)
    }
    guard let text else { return nil }
    let offset = text.fragment.sourceOffset(nearestTo: point.x - text.left)
    return TextPosition(node: text.fragment.node, offset: offset)
  }

  /// Vertical distance first, then horizontal: 0 inside.
  private func distance(from point: Point, to rectangle: Rectangle) -> (Double, Double) {
    let top = rectangle.origin.y
    let bottom = top + rectangle.size.height
    let left = rectangle.origin.x
    let right = left + rectangle.size.width
    let vertical = point.y < top ? top - point.y : max(point.y - bottom, 0)
    let horizontal = point.x < left ? left - point.x : max(point.x - right, 0)
    return (vertical, horizontal)
  }

  private func horizontalDistance(from horizontal: Double, to text: TextLayoutIndex.PlacedText)
    -> Double
  {
    if horizontal < text.left { return text.left - horizontal }
    return max(horizontal - text.right, 0)
  }
}
