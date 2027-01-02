import DisplayList
import Layout

extension LayerPainter {
  /// A line's fragments and the ellipsis of a clamped line, `lineOrigin` being
  /// where it is: clipped to the part `text-overflow` leaves visible, with the
  /// ellipses after them.
  mutating func paintItems(of line: Fragment, at lineOrigin: Point) {
    guard case .line(let fragment) = line else { return }
    let items = fragment.children + (fragment.ellipsis.map { [.text($0)] } ?? [])
    guard let truncation = fragment.truncation else {
      for item in items { paintInlineLevel(item, parentOrigin: lineOrigin) }
      return
    }
    append([truncation.clip(at: lineOrigin)])
    for item in items { paintInlineLevel(item, parentOrigin: lineOrigin) }
    close(.popClip)
    for mark in truncation.marks { paintInlineLevel(.text(mark), parentOrigin: lineOrigin) }
  }
}

extension LineTruncation {
  /// Pushes a clip to the visible part of a line at `lineOrigin`, which
  /// leaves the sides where nothing is hidden and the line's top and bottom
  /// open. It is not snapped to pixels: it falls between two characters.
  func clip(at lineOrigin: Point) -> Command {
    let left = self.left.map { lineOrigin.x + $0 } ?? -OverflowClip.unclippedExtent
    let right = self.right.map { lineOrigin.x + $0 } ?? OverflowClip.unclippedExtent
    return .pushClip(
      rectangle: Rectangle(
        left: left,
        top: lineOrigin.y - OverflowClip.unclippedExtent,
        width: max(right - left, 0),
        height: 2 * OverflowClip.unclippedExtent))
  }
}
