import DisplayList
import Layout

extension LayerPainter {
  /// A line's fragments and the ellipsis of a clamped line, `lineOrigin` being
  /// where it is, less what `text-overflow` hides of them, and the ellipses it
  /// puts after them.
  mutating func paintItems(of line: Fragment, at lineOrigin: Point) {
    guard case .line(let fragment) = line else { return }
    visiblePart = VisiblePart(of: fragment, at: lineOrigin)
    for item in fragment.children + (fragment.ellipsis.map { [.text($0)] } ?? []) {
      paintInlineLevel(item, parentOrigin: lineOrigin)
    }
    visiblePart = nil
    for mark in fragment.truncation?.marks ?? [] {
      paintInlineLevel(.text(mark), parentOrigin: lineOrigin)
    }
  }

  /// Runs `paint`, which paints `rectangle` and what surrounds it, unless
  /// `text-overflow` hides all of it, and in a clip when it hides some.
  mutating func paintVisiblePart(of rectangle: Rectangle, _ paint: (inout Self) -> Void) {
    let left = rectangle.origin.x
    let right = left + rectangle.size.width
    guard let visiblePart, !visiblePart.showsAll(from: left, to: right) else {
      paint(&self)
      return
    }
    guard !visiblePart.hidesAll(from: left, to: right) else { return }
    append([visiblePart.clip])
    paint(&self)
    close(.popClip)
  }
}
