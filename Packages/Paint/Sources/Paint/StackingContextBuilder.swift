import DisplayList
import Layout
import StyleOutput

/// Finds the layers of a fragment tree and sorts them into the stacking
/// contexts they belong to.
struct StackingContextBuilder {
  let styledTree: StyledTree
  let snapping: PixelSnapping

  /// The initial containing block.
  let viewport: Rectangle

  /// The root element's stacking context, with every layer under it.
  func rootLayer(for root: BoxFragment) -> Layer {
    let placed = PlacedBox(box: root, parentOrigin: Point(x: 0, y: 0))
    let transform = transform(of: placed, in: ContainingBoxes(viewport: viewport))
    var layer = Layer(
      placed: placed, role: role(of: root, isRoot: true), isRoot: true, clips: [],
      transform: transform)
    collect(root.shownChildren, in: placed, clips: [], into: &layer)
    return layer
  }

  /// Walks the fragments in `block` in tree order and adds the layers among
  /// them, and among their descendants, to `context`. A stacking context
  /// found on the way collects its own descendants' layers. `lineOrigin` is
  /// where the line the fragments are in is, when they are in one.
  private func collect(
    _ fragments: [Fragment],
    in block: PlacedBox,
    lineOrigin: Point? = nil,
    clips: [Command],
    into context: inout Layer
  ) {
    let parentOrigin = lineOrigin ?? block.origin
    for fragment in fragments {
      guard case .box(let box) = fragment else {
        let origin = parentOrigin.offset(by: fragment.rectangle.origin)
        let lineClips = clips + hiddenOverflow(of: fragment, at: origin)
        collect(fragment.children, in: block, lineOrigin: origin, clips: lineClips, into: &context)
        continue
      }
      let placed = PlacedBox(box: box, parentOrigin: parentOrigin)
      let boxRole = role(of: box, isRoot: false)
      let innerClips = clips + clip(of: placed)
      // An inline or anonymous box forms no containing block for what is in it.
      let isBlock = box.node != nil && box.kind != .inline
      let inner = isBlock ? placed : block
      let innerOrigin = isBlock ? nil : placed.origin
      guard boxRole.isLayer else {
        collect(
          box.shownChildren, in: inner, lineOrigin: innerOrigin, clips: innerClips, into: &context)
        continue
      }
      var layer = Layer(
        placed: placed, role: boxRole, isRoot: false, clips: clips,
        transform: transform(of: placed, in: containingBoxes(of: box, in: block)))
      if boxRole.isStackingContext {
        collect(box.shownChildren, in: inner, lineOrigin: innerOrigin, clips: [], into: &layer)
        context.add(layer)
      } else {
        context.add(layer)
        collect(
          box.shownChildren, in: inner, lineOrigin: innerOrigin, clips: innerClips, into: &context)
      }
    }
  }

  private func role(of box: BoxFragment, isRoot: Bool) -> PaintRole {
    guard let node = box.node else { return .anonymous }
    return PaintRole(style: styledTree.style(of: node), kind: box.kind, isRoot: isRoot)
  }

  private func transform(
    of placed: PlacedBox, in container: @autoclosure () -> ContainingBoxes
  ) -> TransformMatrix? {
    guard let node = placed.box.node else { return nil }
    let style = styledTree.style(of: node)
    guard BoxTransform.applies(to: placed.box.kind, style: style) else { return nil }
    return BoxTransform(style: style).matrix(for: placed.borderBox, in: container())
  }

  /// The boxes of the element that forms `box`'s containing block, given the
  /// box it is in. Layout puts an absolutely positioned box in its
  /// containing block, or, when that is the initial one, in the root element,
  /// which then neither is positioned (or the box is fixed) nor has layout
  /// containment.
  private func containingBoxes(of box: BoxFragment, in block: PlacedBox) -> ContainingBoxes {
    let style = block.box.node.map(styledTree.style) ?? ComputedStyle()
    let position = box.node.map { styledTree.style(of: $0).position }
    let isInInitialBlock =
      position == .fixed || (position == .absolute && style.position == .static)
    if isInInitialBlock, !LayoutContainment.applies(to: block.box.kind, style: style) {
      return ContainingBoxes(viewport: viewport)
    }
    return ContainingBoxes(placed: block, style: style)
  }

  /// The clip that hides what `text-overflow` hides of a line at `origin`.
  private func hiddenOverflow(of fragment: Fragment, at origin: Point) -> [Command] {
    guard case .line(let line) = fragment, let visiblePart = VisiblePart(of: line, at: origin)
    else { return [] }
    return [visiblePart.clip]
  }

  private func clip(of placed: PlacedBox) -> [Command] {
    guard let node = placed.box.node else { return [] }
    let style = styledTree.style(of: node)
    let clip = OverflowClip.push(for: placed, style: style, isRoot: false, snapping: snapping)
    return clip.map { [$0] } ?? []
  }
}
