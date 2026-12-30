import DisplayList
import Layout
import StyleOutput

/// Finds the layers of a fragment tree and sorts them into the stacking
/// contexts they belong to.
struct StackingContextBuilder {
  let styledTree: StyledTree
  let snapping: PixelSnapping

  /// The root element's stacking context, with every layer under it.
  func rootLayer(for root: BoxFragment) -> Layer {
    let placed = PlacedBox(box: root, parentOrigin: Point(x: 0, y: 0))
    var layer = Layer(
      placed: placed, role: role(of: root, isRoot: true), isRoot: true, clips: [],
      transform: transform(of: placed))
    collect(root.children, parentOrigin: placed.origin, clips: [], into: &layer)
    return layer
  }

  /// Walks fragments in tree order and adds the layers among them, and among
  /// their descendants, to `context`. A stacking context found on the way
  /// collects its own descendants' layers.
  private func collect(
    _ fragments: [Fragment],
    parentOrigin: Point,
    clips: [Command],
    into context: inout Layer
  ) {
    for fragment in fragments {
      guard case .box(let box) = fragment else {
        let origin = parentOrigin.offset(by: fragment.rectangle.origin)
        collect(fragment.children, parentOrigin: origin, clips: clips, into: &context)
        continue
      }
      let placed = PlacedBox(box: box, parentOrigin: parentOrigin)
      let boxRole = role(of: box, isRoot: false)
      let innerClips = clips + clip(of: placed)
      guard boxRole.isLayer else {
        collect(box.children, parentOrigin: placed.origin, clips: innerClips, into: &context)
        continue
      }
      var layer = Layer(
        placed: placed, role: boxRole, isRoot: false, clips: clips, transform: transform(of: placed)
      )
      if boxRole.isStackingContext {
        collect(box.children, parentOrigin: placed.origin, clips: [], into: &layer)
        context.add(layer)
      } else {
        context.add(layer)
        collect(box.children, parentOrigin: placed.origin, clips: innerClips, into: &context)
      }
    }
  }

  private func role(of box: BoxFragment, isRoot: Bool) -> PaintRole {
    guard let node = box.node else { return .anonymous }
    return PaintRole(style: styledTree.style(of: node), kind: box.kind, isRoot: isRoot)
  }

  private func transform(of placed: PlacedBox) -> TransformMatrix? {
    guard let node = placed.box.node else { return nil }
    let style = styledTree.style(of: node)
    guard BoxTransform.applies(to: placed.box.kind, style: style) else { return nil }
    return BoxTransform(style: style).matrix(for: placed.borderBox)
  }

  private func clip(of placed: PlacedBox) -> [Command] {
    guard let node = placed.box.node else { return [] }
    let style = styledTree.style(of: node)
    let clip = OverflowClip.push(for: placed, style: style, isRoot: false, snapping: snapping)
    return clip.map { [$0] } ?? []
  }
}
