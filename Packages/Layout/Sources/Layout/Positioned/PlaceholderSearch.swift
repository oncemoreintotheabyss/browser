import DisplayList
import StyleOutput

/// A static position placeholder found in a fragment tree.
struct FoundPlaceholder {
  /// A box fragment above the placeholder.
  struct Ancestor {
    /// The indices of children from the root down to it; empty for the
    /// root.
    var path: [Int]

    var node: StyledNodeID?
    var kind: BoxFragmentKind

    /// The top-left corner of its border box, in absolute coordinates.
    var origin: Point

    /// Its padding box, in absolute coordinates.
    var paddingBox: Rectangle

    /// Its content box, in absolute coordinates.
    var contentBox: Rectangle
  }

  var node: StyledNodeID

  /// The indices of children from the root down to the placeholder.
  var path: [Int]

  /// The placeholder's rectangle, in absolute coordinates.
  var rectangle: Rectangle

  /// The box fragments above it, the root first.
  var ancestors: [Ancestor]
}

/// Finds the first placeholder in document order whose node is still
/// waiting to be placed.
struct PlaceholderSearch {
  var pending: Set<StyledNodeID>

  func first(in root: BoxFragment) -> FoundPlaceholder? {
    guard !pending.isEmpty else { return nil }
    var path: [Int] = []
    var ancestors: [FoundPlaceholder.Ancestor] = []
    return search(.box(root), path: &path, offset: .zero, ancestors: &ancestors)
  }

  /// `path` and `ancestors` are the walk's own, pushed onto going down and
  /// popped coming back, so that a node costs no new arrays; they are copied
  /// only into the placeholder found.
  private func search(
    _ fragment: Fragment,
    path: inout [Int],
    offset: Point,
    ancestors: inout [FoundPlaceholder.Ancestor]
  ) -> FoundPlaceholder? {
    let rectangle = fragment.rectangle
    let origin = Point(x: offset.x + rectangle.origin.x, y: offset.y + rectangle.origin.y)
    var isAncestor = false
    if case .box(let box) = fragment {
      if let node = box.node, pending.contains(node), !path.isEmpty {
        return FoundPlaceholder(
          node: node,
          path: path,
          rectangle: Rectangle(origin: origin, size: rectangle.size),
          ancestors: ancestors
        )
      }
      ancestors.append(Self.ancestor(box, path: path, origin: origin))
      isAncestor = true
    }
    defer {
      if isAncestor { ancestors.removeLast() }
    }
    for (index, child) in fragment.children.enumerated() {
      path.append(index)
      defer { path.removeLast() }
      if let found = search(child, path: &path, offset: origin, ancestors: &ancestors) {
        return found
      }
    }
    return nil
  }

  private static func ancestor(
    _ box: BoxFragment,
    path: [Int],
    origin: Point
  ) -> FoundPlaceholder.Ancestor {
    // A table's `position` is its wrapper box's, which has no border (CSS
    // Tables 3, section 3.6.1).
    let paddingBox =
      box.tableGrid == nil
      ? Rectangle(
        origin: Point(x: origin.x + box.border.left, y: origin.y + box.border.top),
        size: box.paddingBox.size)
      : Rectangle(origin: origin, size: box.borderBox.size)
    return FoundPlaceholder.Ancestor(
      path: path,
      node: box.node,
      kind: box.kind,
      origin: origin,
      paddingBox: paddingBox,
      contentBox: Rectangle(
        origin: Point(
          x: origin.x + box.border.left + box.padding.left,
          y: origin.y + box.border.top + box.padding.top),
        size: box.contentBox.size
      )
    )
  }
}

/// The containing block an inline box forms for the absolutely positioned
/// boxes inside it: "the bounding box around the padding boxes of the first
/// and the last inline boxes generated for that element" (CSS 2, section
/// 10.1).
struct InlineContainingBlock {
  let node: StyledNodeID

  /// The bounding box in absolute coordinates, or nil when the inline box
  /// has no fragment.
  func rectangle(in root: BoxFragment) -> Rectangle? {
    var pieces: [Rectangle] = []
    collect(.box(root), offset: .zero, into: &pieces)
    guard let first = pieces.first, let last = pieces.last else { return nil }
    let left = min(first.origin.x, last.origin.x)
    let top = min(first.origin.y, last.origin.y)
    let right = max(first.origin.x + first.size.width, last.origin.x + last.size.width)
    let bottom = max(first.origin.y + first.size.height, last.origin.y + last.size.height)
    return Rectangle(left: left, top: top, width: right - left, height: bottom - top)
  }

  private func collect(_ fragment: Fragment, offset: Point, into pieces: inout [Rectangle]) {
    let rectangle = fragment.rectangle
    let origin = Point(x: offset.x + rectangle.origin.x, y: offset.y + rectangle.origin.y)
    if case .box(let box) = fragment, box.node == node, box.kind == .inline {
      pieces.append(
        Rectangle(
          origin: Point(x: origin.x + box.border.left, y: origin.y + box.border.top),
          size: box.paddingBox.size
        ))
    }
    for child in fragment.children {
      collect(child, offset: origin, into: &pieces)
    }
  }
}
