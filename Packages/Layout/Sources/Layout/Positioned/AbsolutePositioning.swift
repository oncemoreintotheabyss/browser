import DisplayList
import StyleOutput

/// Lays out the absolutely positioned boxes of a document once everything
/// in normal flow is laid out, and puts each in its containing block's
/// fragment.
///
/// [CSS 2, section 10.1](https://drafts.csswg.org/css2/#containing-block-details):
/// "If the element has 'position: fixed', the containing block is
/// established by the viewport [...]. If the element has 'position:
/// absolute', the containing block is established by the nearest ancestor
/// with a 'position' of 'absolute', 'relative' or 'fixed', in the following
/// way:
///
/// 1. In the case that the ancestor is an inline element, the containing
///    block is the bounding box around the padding boxes of the first and
///    the last inline boxes generated for that element. [...]
/// 2. Otherwise, the containing block is formed by the padding edge of the
///    ancestor.
///
/// If there is no such ancestor, the containing block is the initial
/// containing block." A sticky ancestor counts as positioned too
/// ([CSS Position 3, section 2.1](https://drafts.csswg.org/css-position-3/#def-cb)).
///
/// Normal flow leaves a placeholder where each such box would have been
/// (see ``StaticPosition``). One at a time, in document order, a
/// placeholder is found with its absolute position and its ancestors, taken
/// out, and the box laid out against its containing block and inserted as
/// a child of the containing block's fragment (the root's, for the
/// viewport and the initial containing block). A box placed this way may
/// hold placeholders of its own, which come up in later rounds.
struct AbsolutePositioning {
  let tree: StyledTree

  /// The absolutely positioned boxes, by node.
  let boxes: [StyledNodeID: Box]

  let viewport: Size
  let layout: AbsoluteBoxLayout

  /// The root's fragment with every absolutely positioned box placed in it.
  func placingBoxes(in root: BoxFragment) -> BoxFragment {
    var root = root
    var search = PlaceholderSearch(pending: Set(boxes.keys))
    while let found = search.first(in: root) {
      search.pending.remove(found.node)
      guard let box = boxes[found.node] else { continue }
      place(box, found: found, in: &root)
    }
    return root
  }

  private func place(_ box: Box, found: FoundPlaceholder, in root: inout BoxFragment) {
    let container = containingBlock(of: box, found: found, root: root)
    let flex = flexStaticPosition(of: box, found: found)
    var fragment = layout.layout(
      box,
      in: container.rectangle,
      direction: container.direction,
      staticPosition: flex?.rectangle ?? found.rectangle,
      staticAlignment: flex?.position.alignment,
      staticOverflowAlignment: flex?.position.overflowAlignment ?? (nil, nil)
    )
    fragment.borderBox.origin.x -= container.parent.origin.x
    fragment.borderBox.origin.y -= container.parent.origin.y
    // The box goes among the containing block's children in place of the
    // placeholder, or right after the child the placeholder was inside, so
    // that positioned boxes stay roughly in tree order for painting.
    let depth = container.parent.path.count
    let index = found.path[depth]
    let insertion = found.path.count == depth + 1 ? index : index + 1
    root.removeDescendant(at: found.path[...])
    root.insert(.box(fragment), under: container.parent.path[...], at: insertion)
  }

  /// For a box whose placeholder is a flex container's child, the
  /// container's content box, which is the static-position rectangle, and
  /// where in it the box goes (see ``FlexStaticPosition``).
  private func flexStaticPosition(
    of box: Box,
    found: FoundPlaceholder
  ) -> (rectangle: Rectangle, position: FlexStaticPosition)? {
    guard let parent = found.ancestors.last, let node = parent.node else { return nil }
    let style = tree.style(of: node)
    guard case .box(_, .flex, _) = style.display else { return nil }
    return (parent.contentBox, FlexStaticPosition(container: style, child: box.style))
  }

  /// What a containing block comes to: the fragment the box goes into, the
  /// rectangle it is placed in, in absolute coordinates, and its direction.
  private struct Container {
    var parent: FoundPlaceholder.Ancestor
    var rectangle: Rectangle
    var direction: Direction
  }

  private func containingBlock(
    of box: Box,
    found: FoundPlaceholder,
    root: BoxFragment
  ) -> Container {
    let rootAncestor = found.ancestors[0]
    let viewportBlock = Container(
      parent: rootAncestor,
      rectangle: Rectangle(origin: .zero, size: viewport),
      direction: tree.root.map { tree.style(of: $0).direction } ?? .leftToRight
    )
    let isFixed = box.style.position == .fixed
    // A box with layout containment holds both kinds (CSS Containment 2,
    // section 3.3); a positioned one only absolutely positioned boxes.
    let positioned = found.ancestors.last { ancestor in
      guard let node = ancestor.node else { return false }
      let style = tree.style(of: node)
      if ancestor.kind != .inline, style.containsLayout { return true }
      return !isFixed && style.position != .static
    }
    guard let positioned, let node = positioned.node else { return viewportBlock }
    let rectangle =
      positioned.kind == .inline
      ? InlineContainingBlock(node: node).rectangle(in: root) ?? positioned.paddingBox
      : positioned.paddingBox
    return Container(
      parent: positioned,
      rectangle: rectangle,
      direction: tree.style(of: node).direction
    )
  }
}
