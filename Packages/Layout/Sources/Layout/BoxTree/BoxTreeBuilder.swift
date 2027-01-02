import StyleOutput

/// Builds the box tree from the styled tree.
///
/// [CSS Display 4, section 2](https://drafts.csswg.org/css-display-4/#the-display-properties)
/// says which boxes an element generates;
/// [CSS 2, sections 9.2.1.1 and 9.2.2.1](https://drafts.csswg.org/css2/#anonymous-block-level)
/// say where anonymous boxes are added.
struct BoxTreeBuilder {
  let tree: StyledTree

  /// The root element's box, or nil when the tree is empty or its root has
  /// `display: none`.
  func build() -> Box? {
    guard let root = tree.root else { return nil }
    let style = tree.style(of: root)
    guard style.display != .none else { return nil }
    // The root element's box is always block-level. Style blockifies it
    // (CSS Display 4, section 2.7); this holds the line for a tree that
    // did not come from Style.
    var box = Box(kind: .block, node: root, style: style)
    box.isRoot = true
    box.children = tree.children(of: root).flatMap(boxes)
    takeOutsideMarker(from: &box)
    return AnonymousBoxes.wrappingInlineRuns(in: AnonymousBoxes.wrappingTableParts(in: box))
  }

  /// Moves a list item's `::marker` box out of its children when
  /// `list-style-position` is `outside`.
  ///
  /// [CSS Lists 3, section 3.5](https://drafts.csswg.org/css-lists-3/#list-style-position-property):
  /// "outside: The ::marker pseudo-element is an outside list item
  /// marker", which section 3.1 places "outside the principal block box"
  /// and lays out as an inline-block would be. An `inside` marker stays
  /// the item's first inline box, where Style put it.
  private func takeOutsideMarker(from box: inout Box) {
    guard case .box(_, _, isListItem: true) = box.style.display,
      box.style.listStylePosition == .outside,
      let index = box.children.firstIndex(where: isMarker)
    else { return }
    var marker = box.children.remove(at: index)
    marker.kind = .atomicInline
    box.outsideMarkers = [marker]
  }

  private func isMarker(_ box: Box) -> Bool {
    guard let node = box.node else { return false }
    if case .text = box.kind { return false }
    return tree.origin(of: node).pseudoElement == .marker
  }

  /// The boxes a styled node generates in its parent: none, one, or, for an
  /// element with `display: contents` or an inline box split around a block,
  /// several.
  func boxes(for node: StyledNodeID) -> [Box] {
    boxes(for: node, style: tree.style(of: node))
  }

  /// The boxes a styled node generates with `style` in place of its
  /// computed style.
  func boxes(for node: StyledNodeID, style computedStyle: ComputedStyle) -> [Box] {
    if let text = tree.text(of: node) {
      return [Box(kind: .text(text), node: node, style: computedStyle)]
    }
    var style = computedStyle
    style.display = computedStyle.displayWithoutWebKitBox.laidOut
    if case .box(_, .webkitBox, _) = computedStyle.display {
      style.flexDirection = computedStyle.webkitBoxDirection
    }
    if let content = tree.replacedContent(of: node) {
      return replacedBoxes(for: node, style: style, content: content)
    }
    let children = tree.children(of: node)
    switch style.display {
    case .none:
      return []
    case .contents:
      return children.flatMap(boxes)
    case .box, .layoutInternal:
      var box = Box(kind: kind(for: style.display), node: node, style: style)
      box.isFieldset = tree.elementName(of: node) == "fieldset"
      box.lineClamp = computedStyle.lineClamp
      box.tableSpan = tree.tableSpan(of: node)
      if box.isOutOfFlow {
        // Out-of-flow boxes are blockified (CSS 2, section 9.7). Style has
        // done it; this holds the line for a tree that did not come from
        // Style.
        box.kind = .block
      }
      if box.isFieldset {
        (box.renderedLegends, box.children) = fieldsetBoxes(for: children)
      } else {
        box.children = children.flatMap(boxes)
      }
      takeOutsideMarker(from: &box)
      if box.isFlexContainer { return [AnonymousBoxes.wrappingFlexItems(in: box)] }
      if box.isGridContainer { return [AnonymousBoxes.wrappingGridItems(in: box)] }
      if box.isTable || box.tablePart != nil { return [AnonymousBoxes.fixingTable(box)] }
      box = AnonymousBoxes.wrappingTableParts(in: box)
      return box.kind == .inline
        ? AnonymousBoxes.splittingAroundBlocks(box)
        : [AnonymousBoxes.wrappingInlineRuns(in: box)]
    }
  }

  /// The box of a replaced element: block-level when its outer display
  /// type is `block` or it is out of flow, an atomic inline otherwise, and
  /// with no children either way.
  ///
  /// [CSS Display 4, section 2.5](https://drafts.csswg.org/css-display-4/#unbox):
  /// `display: contents` on a replaced element computes to `none`.
  private func replacedBoxes(
    for node: StyledNodeID,
    style: ComputedStyle,
    content: ReplacedContent
  ) -> [Box] {
    switch style.display {
    case .none, .contents:
      return []
    case .box(.inline, _, _), .box(.runIn, _, _):
      var box = Box(kind: .atomicInline, node: node, style: style)
      box.replaced = content
      if box.isOutOfFlow { box.kind = .block }
      return [box]
    case .box(.block, _, _), .layoutInternal:
      var box = Box(kind: .block, node: node, style: style)
      box.replaced = content
      return [box]
    }
  }

  /// The kind of box a `display` value makes.
  ///
  /// Only flow layout exists so far. A flex, grid, or table container is
  /// laid out as a block container that starts a block formatting context,
  /// and the parts of a table as blocks.
  private func kind(for display: Display) -> Box.Kind {
    switch display {
    case .box(.inline, .flow, _), .box(.runIn, .flow, _): .inline
    case .box(.inline, _, _), .box(.runIn, _, _): .atomicInline
    case .box(.block, _, _), .contents, .layoutInternal, .none: .block
    }
  }
}
