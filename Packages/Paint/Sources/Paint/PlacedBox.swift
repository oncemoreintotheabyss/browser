import DisplayList
import Layout

/// A box fragment and where it is on the page.
///
/// A fragment's rectangle is relative to its parent fragment's, so a walk
/// down the tree carries the absolute position of the parent along.
struct PlacedBox {
  var box: BoxFragment

  /// The absolute position of the top-left corner of the parent fragment's
  /// rectangle: what `box.borderBox` is relative to.
  var parentOrigin: Point

  /// The absolute position of the top-left corner of the border box: what
  /// the box's children are relative to.
  var origin: Point {
    parentOrigin.offset(by: box.borderBox.origin)
  }

  /// The border box, in absolute coordinates.
  var borderBox: Rectangle {
    Rectangle(origin: origin, size: box.borderBox.size)
  }

  /// The box to paint the background, border, and shadows of: for a table
  /// with captions, the bordered box inside it, and otherwise this one.
  var decorated: PlacedBox {
    guard box.tableGrid != nil else { return self }
    var decorated = self
    decorated.box.borderBox = box.decorationBox
    decorated.box.tableGrid = nil
    return decorated
  }

  /// The padding box, in absolute coordinates.
  var paddingBox: Rectangle {
    let padding = box.paddingBox
    return Rectangle(origin: parentOrigin.offset(by: padding.origin), size: padding.size)
  }
}

extension Point {
  /// This point moved by another point's coordinates.
  func offset(by other: Point) -> Point {
    Point(x: x + other.x, y: y + other.y)
  }
}

extension Rectangle {
  var center: Point { Point(x: origin.x + size.width / 2, y: origin.y + size.height / 2) }
}
