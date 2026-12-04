import DisplayList
import Layout
import StyleOutput

/// Paints layers into a list of commands, in the order of
/// [CSS 2, appendix E.2](https://drafts.csswg.org/css2/#painting-order).
///
/// The steps that apply so far, for a stacking context or a box painted as
/// if it were one:
///
/// 1. Its own background and border (for the root, the canvas has the
///    background).
/// 2. Child stacking contexts with negative levels.
/// 3. The backgrounds and borders of its in-flow, non-positioned,
///    block-level descendants, in tree order.
/// 4. Its inline content, line by line: for each box on the line its
///    background and border, then its text; an inline-block "as if it
///    generated a new stacking context".
/// 5. Positioned descendants and child stacking contexts of level 0, in
///    tree order.
/// 6. Child stacking contexts with positive levels.
///
/// Floats (step 5 of the appendix) are laid out in flow by Layout and so are
/// painted as blocks; outlines (step 10) are not in the computed style.
struct LayerPainter {
  let styledTree: StyledTree
  let snapping: PixelSnapping

  /// Elements whose background is on the canvas instead of their own box.
  let propagatedBackgrounds: Set<StyledNodeID>

  /// What has been painted so far.
  private(set) var commands: [Command] = []

  init(styledTree: StyledTree, snapping: PixelSnapping, propagatedBackgrounds: Set<StyledNodeID>) {
    self.styledTree = styledTree
    self.snapping = snapping
    self.propagatedBackgrounds = propagatedBackgrounds
  }

  /// Paints a layer and the layers inside it.
  mutating func paint(_ layer: Layer) {
    for clip in layer.clips {
      commands.append(.pushClip(rectangle: clip))
    }
    if let opacity = layer.role.opacity {
      commands.append(.pushOpacity(opacity: opacity))
    }
    paintDecorations(of: layer.placed)
    let clip = ownClip(of: layer.placed, isRoot: layer.isRoot)
    if let clip {
      commands.append(.pushClip(rectangle: clip))
    }
    for child in layer.negativeLayers {
      paint(child)
    }
    paintContent(of: layer.placed)
    for child in layer.zeroLayers + layer.positiveLayers {
      paint(child)
    }
    if clip != nil {
      close(.popClip)
    }
    if layer.role.opacity != nil {
      close(.popOpacity)
    }
    for _ in layer.clips {
      close(.popClip)
    }
  }

  /// Appends a pop, or, when nothing was drawn since the matching push,
  /// removes that push instead: an empty clip or group draws nothing.
  private mutating func close(_ pop: Command) {
    switch (commands.last, pop) {
    case (.pushClip?, .popClip), (.pushOpacity?, .popOpacity):
      commands.removeLast()
    default:
      commands.append(pop)
    }
  }

  /// Everything inside a box that its own stacking context paints: steps 3
  /// and 4 for a block container, or the inline content of an inline box.
  private mutating func paintContent(of placed: PlacedBox) {
    guard placed.box.kind != .inline else {
      for child in placed.box.children {
        paintInlineLevel(child, parentOrigin: placed.origin)
      }
      return
    }
    paintBlockBackgrounds(in: placed)
    paintInlineContent(in: placed)
  }

  /// Step 3: the backgrounds and borders of the in-flow, non-positioned,
  /// block-level descendants of a box, in tree order.
  private mutating func paintBlockBackgrounds(in placed: PlacedBox) {
    for child in placed.box.children {
      guard case .box(let box) = child, box.kind == .block, !isLayer(box) else { continue }
      let childPlaced = PlacedBox(box: box, parentOrigin: placed.origin)
      paintDecorations(of: childPlaced)
      clipped(childPlaced) { $0.paintBlockBackgrounds(in: childPlaced) }
    }
  }

  /// Step 4: the inline content of a box's block-level descendants, line by
  /// line.
  private mutating func paintInlineContent(in placed: PlacedBox) {
    for child in placed.box.children {
      guard case .box(let box) = child else {
        let lineOrigin = placed.origin.offset(by: child.rectangle.origin)
        for item in child.children {
          paintInlineLevel(item, parentOrigin: lineOrigin)
        }
        continue
      }
      guard box.kind == .block, !isLayer(box) else { continue }
      let childPlaced = PlacedBox(box: box, parentOrigin: placed.origin)
      clipped(childPlaced) { $0.paintInlineContent(in: childPlaced) }
    }
  }

  /// One fragment on a line: a piece of an inline box with what is inside
  /// it, or an inline-block, painted whole.
  private mutating func paintInlineLevel(_ fragment: Fragment, parentOrigin: Point) {
    guard case .box(let box) = fragment, !isLayer(box) else { return }
    let placed = PlacedBox(box: box, parentOrigin: parentOrigin)
    paintDecorations(of: placed)
    guard box.kind == .atomicInline else {
      for child in box.children {
        paintInlineLevel(child, parentOrigin: placed.origin)
      }
      return
    }
    clipped(placed) {
      $0.paintBlockBackgrounds(in: placed)
      $0.paintInlineContent(in: placed)
    }
  }

  /// A box's background and border, unless it is not visible.
  ///
  /// [CSS 2, section 11.2](https://drafts.csswg.org/css2/#visibility):
  /// with `visibility: hidden` "The generated box is invisible (fully
  /// transparent, nothing is drawn), but still affects layout. Furthermore,
  /// descendants of the element will be visible if they have
  /// 'visibility: visible'." `collapse` means the same outside tables.
  private mutating func paintDecorations(of placed: PlacedBox) {
    guard let node = placed.box.node else { return }
    let style = styledTree.style(of: node)
    guard style.visibility == .visible else { return }
    let decorations = BoxDecorations(placed: placed, style: style, snapping: snapping)
    commands.append(
      contentsOf: decorations.commands(paintsBackground: !propagatedBackgrounds.contains(node))
    )
  }

  /// Runs `paint` with the box's overflow clip pushed, if it has one.
  private mutating func clipped(_ placed: PlacedBox, _ paint: (inout Self) -> Void) {
    let clip = ownClip(of: placed, isRoot: false)
    if let clip {
      commands.append(.pushClip(rectangle: clip))
    }
    paint(&self)
    if clip != nil {
      close(.popClip)
    }
  }

  private func ownClip(of placed: PlacedBox, isRoot: Bool) -> Rectangle? {
    guard let node = placed.box.node else { return nil }
    return OverflowClip.rectangle(
      for: placed,
      style: styledTree.style(of: node),
      isRoot: isRoot,
      snapping: snapping
    )
  }

  private func isLayer(_ box: BoxFragment) -> Bool {
    guard let node = box.node else { return false }
    return PaintRole(style: styledTree.style(of: node), isRoot: false).isLayer
  }
}
