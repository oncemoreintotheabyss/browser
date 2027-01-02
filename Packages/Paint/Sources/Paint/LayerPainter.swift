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
/// 4. Its non-positioned floats, each painted whole.
/// 5. Its inline content, line by line: for each box on the line its
///    background and border, then its text; an inline-block "as if it
///    generated a new stacking context".
/// 6. Positioned descendants and child stacking contexts of level 0, in
///    tree order.
/// 7. Child stacking contexts with positive levels.
///
/// Outlines (step 10 of the appendix) are not in the computed style.
struct LayerPainter {
  let styledTree: StyledTree
  let snapping: PixelSnapping
  let textShaper: any GlyphRunShaping

  /// Elements whose background is on the canvas instead of their own box.
  let propagatedBackgrounds: Set<StyledNodeID>
  let selection: TextSelectionHighlight?

  /// What has been painted so far.
  private(set) var commands: [Command] = []

  /// The line box being painted, absolute, for selection highlights.
  private var line: Rectangle?

  /// The part of that line `text-overflow` leaves visible, or nil when it
  /// hides nothing.
  var visiblePart: VisiblePart?

  init(
    styledTree: StyledTree,
    snapping: PixelSnapping,
    textShaper: any GlyphRunShaping,
    propagatedBackgrounds: Set<StyledNodeID>,
    selection: TextSelectionHighlight? = nil
  ) {
    self.styledTree = styledTree
    self.snapping = snapping
    self.textShaper = textShaper
    self.propagatedBackgrounds = propagatedBackgrounds
    self.selection = selection
  }

  /// Paints a layer and the layers inside it.
  mutating func paint(_ layer: Layer) {
    if let transform = layer.transform, !transform.isInvertible { return }
    commands += layer.clips
    if let transform = layer.transform {
      commands.append(.pushTransform(transform: transform.affineTransform))
    }
    if let opacity = layer.role.opacity {
      commands.append(.pushOpacity(opacity: opacity))
    }
    paintDecorations(of: layer.placed)
    let clip = ownClip(of: layer.placed, isRoot: layer.isRoot)
    if let clip {
      commands.append(clip)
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
    if layer.transform != nil {
      close(.popTransform)
    }
    for _ in layer.clips {
      close(.popClip)
    }
  }

  /// Appends a pop, or, when nothing was drawn since the matching push,
  /// removes that push instead: an empty clip or group draws nothing.
  mutating func close(_ pop: Command) {
    switch (commands.last, pop) {
    case (.pushClip?, .popClip), (.pushRoundedClip?, .popClip), (.pushOpacity?, .popOpacity),
      (.pushTransform?, .popTransform):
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
    paintFloats(in: placed)
    paintInlineContent(in: placed)
  }

  /// A box painted whole, "as if it created a new stacking context": its
  /// background and border, then its block backgrounds, floats, and inline
  /// content. Its layers belong to the stacking context around it.
  private mutating func paintAtomically(_ placed: PlacedBox) {
    paintDecorations(of: placed)
    clipped(placed) {
      $0.paintBlockBackgrounds(in: placed)
      $0.paintFloats(in: placed)
      $0.paintInlineContent(in: placed)
    }
  }

  /// Step 3: the backgrounds and borders of the in-flow, non-positioned,
  /// block-level descendants of a box, in tree order, apart from a table's
  /// (`paintTableBackgrounds`).
  mutating func paintBlockBackgrounds(in placed: PlacedBox) {
    if holdsTableCells(placed.box) { return paintTableBackgrounds(in: placed) }
    for child in placed.box.shownChildren {
      guard case .box(let box) = child, isInFlowBlock(box) else { continue }
      let childPlaced = PlacedBox(box: box, parentOrigin: placed.origin)
      paintDecorations(of: childPlaced)
      clipped(childPlaced) { $0.paintBlockBackgrounds(in: childPlaced) }
    }
  }

  /// Step 5 of appendix E: "All non-positioned floating descendants, in
  /// tree order. For each one of these, treat the element as if it created
  /// a new stacking context". Floats are found through the in-flow blocks
  /// around them; a float inside a float is painted with it.
  private mutating func paintFloats(in placed: PlacedBox) {
    for child in placed.box.shownChildren {
      guard case .box(let box) = child, box.kind == .block, !isLayer(box) else { continue }
      let childPlaced = PlacedBox(box: box, parentOrigin: placed.origin)
      if isFloat(box) {
        paintAtomically(childPlaced)
      } else {
        clipped(childPlaced) { $0.paintFloats(in: childPlaced) }
      }
    }
  }

  /// Step 4: the inline content of a box's block-level descendants, line by
  /// line.
  private mutating func paintInlineContent(in placed: PlacedBox) {
    paintReplacedContent(of: placed)
    for child in placed.box.shownChildren {
      guard case .box(let box) = child else {
        let lineOrigin = placed.origin.offset(by: child.rectangle.origin)
        line = Rectangle(origin: lineOrigin, size: child.rectangle.size)
        paintItems(of: child, at: lineOrigin)
        line = nil
        continue
      }
      guard isInFlowBlock(box) else { continue }
      let childPlaced = PlacedBox(box: box, parentOrigin: placed.origin)
      clipped(childPlaced) { $0.paintInlineContent(in: childPlaced) }
    }
  }

  /// One fragment on a line: a run of text, a piece of an inline box with
  /// what is inside it, or an inline-block, painted whole.
  mutating func paintInlineLevel(_ fragment: Fragment, parentOrigin: Point) {
    if case .text(let text) = fragment {
      paintText(text, parentOrigin: parentOrigin)
      return
    }
    guard case .box(let box) = fragment, !isLayer(box) else { return }
    let placed = PlacedBox(box: box, parentOrigin: parentOrigin)
    guard box.kind == .atomicInline else {
      paintVisiblePart(of: placed.borderBox) { $0.paintDecorations(of: placed) }
      for child in box.children {
        paintInlineLevel(child, parentOrigin: placed.origin)
      }
      return
    }
    paintVisiblePart(of: placed.borderBox) {
      // Its own lines hide nothing of this one.
      let outside = $0.visiblePart
      $0.visiblePart = nil
      $0.paintAtomically(placed)
      $0.visiblePart = outside
    }
  }

  /// A run of text, in its parent element's `color` and font, with its
  /// origin `baseline` below the top of its rectangle (step 7.2.1.4.1 of
  /// appendix E: "the text"). A text node's style is its parent element's,
  /// so its parent's `visibility` decides.
  ///
  /// Text that is only spaces and tabs draws no ink and is skipped
  /// (`TextFragmentShaper`). Selected text has its highlight painted first,
  /// behind it, spaces included. Underlines and overlines go between the
  /// highlight and the text, line-throughs over the text, spaces included
  /// (`TextDecorationPainter`).
  private mutating func paintText(_ text: TextFragment, parentOrigin: Point) {
    let style = styledTree.style(of: text.node)
    guard style.visibility == .visible else { return }
    if let highlight = selection?.rectangle(for: text, parentOrigin: parentOrigin, line: line),
      let color = selection?.color
    {
      paintVisiblePart(of: highlight) {
        $0.commands.append(.fillRectangle(rectangle: $0.snapping.snap(highlight), color: color))
      }
    }
    let shaper = TextFragmentShaper(
      styledTree: styledTree, textShaper: textShaper, snapping: snapping)
    let origin = shaper.origin(of: text, parentOrigin: parentOrigin)
    let decorations = TextDecorationPainter(
      styledTree: styledTree, textShaper: textShaper, snapping: snapping)
    let decorating = decorations.decoratingStyles(of: text.node)
    let rectangle = Rectangle(origin: origin, size: text.rectangle.size)
    let runs = shaper.glyphRuns(of: text, parentOrigin: parentOrigin, visiblePart: visiblePart)
    commands += textShadows(of: runs, style: style)
    func decorate(_ painter: inout Self, _ layer: TextDecorationPainter.Layer) {
      let lines = decorations.commands(
        for: decorating, rectangle: rectangle, baseline: origin.y, layer: layer)
      guard !lines.isEmpty else { return }
      painter.paintVisiblePart(of: rectangle) { $0.commands += lines }
    }
    decorate(&self, .underText)
    commands += runs.map { .drawGlyphRun(glyphRun: $0) }
    decorate(&self, .overText)
  }

  /// A box's background and border, unless it is not visible or is a table's
  /// row or row group, whose background is painted in its cells.
  ///
  /// [CSS 2, section 11.2](https://drafts.csswg.org/css2/#visibility):
  /// with `visibility: hidden` "The generated box is invisible (fully
  /// transparent, nothing is drawn), but still affects layout. Furthermore,
  /// descendants of the element will be visible if they have
  /// 'visibility: visible'." `collapse` means the same outside tables.
  mutating func paintDecorations(of placed: PlacedBox) {
    guard let node = placed.box.node, !isTrack(placed.box), placed.box.isHiddenEmptyCell != true
    else { return }
    let style = styledTree.style(of: node)
    guard style.visibility == .visible else { return }
    let decorations = BoxDecorations(
      placed: placed.decorated,
      style: style,
      snapping: snapping,
      styledTree: styledTree,
      textShaper: textShaper
    )
    commands.append(
      contentsOf: decorations.commands(paintsBackground: !propagatedBackgrounds.contains(node))
    )
  }

  /// A replaced element's image (step 7.1 of appendix E for a block-level
  /// one: "If the element is a block-level replaced element, then: the
  /// replaced content, atomically"; an inline one is painted whole in its
  /// place on the line, which comes here too). A replaced box has no
  /// children, so what follows in its steps paints nothing.
  private mutating func paintReplacedContent(of placed: PlacedBox) {
    guard let node = placed.box.node, let content = styledTree.replacedContent(of: node) else {
      return
    }
    let image = ReplacedImage(
      placed: placed, content: content, style: styledTree.style(of: node), snapping: snapping)
    commands += image.commands
  }

  /// Runs `paint` with the box's overflow clip pushed, if it has one.
  mutating func clipped(_ placed: PlacedBox, _ paint: (inout Self) -> Void) {
    let clip = ownClip(of: placed, isRoot: false)
    if let clip {
      commands.append(clip)
    }
    paint(&self)
    if clip != nil {
      close(.popClip)
    }
  }

  /// The command pushing the box's own overflow clip, if it has one.
  private func ownClip(of placed: PlacedBox, isRoot: Bool) -> Command? {
    guard let node = placed.box.node else { return nil }
    return OverflowClip.push(
      for: placed,
      style: styledTree.style(of: node),
      isRoot: isRoot,
      snapping: snapping
    )
  }

  func isLayer(_ box: BoxFragment) -> Bool {
    guard let node = box.node else { return false }
    return PaintRole(style: styledTree.style(of: node), kind: box.kind, isRoot: false).isLayer
  }

  /// Whether a box has `float` other than `none`. Style blockifies floats,
  /// so a float's fragment is a block.
  private func isFloat(_ box: BoxFragment) -> Bool {
    guard let node = box.node else { return false }
    return styledTree.style(of: node).float != .none
  }

  /// Whether a box is an in-flow, non-positioned, block-level box: what
  /// steps 4 and 7 of appendix E walk.
  func isInFlowBlock(_ box: BoxFragment) -> Bool {
    box.kind == .block && !isLayer(box) && !isFloat(box)
  }
}

extension LayerPainter {
  /// Adds commands made in another file.
  mutating func append(_ more: [Command]) {
    commands += more
  }
}
