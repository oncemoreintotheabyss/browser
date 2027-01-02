import StyleOutput

/// One box of the box tree: what an element, a run of text, or the rules for
/// anonymous boxes generated, before anything is measured or placed.
///
/// [CSS Display 4, section 1.1](https://drafts.csswg.org/css-display-4/#intro)
struct Box: Hashable, Sendable {
  /// What a box is, as far as layout tells boxes apart.
  enum Kind: Hashable, Sendable {
    /// An inline-level block container (`display: inline-block`).
    case atomicInline

    /// A block-level block container. After the box tree is built its
    /// children are either all block-level or all inline-level.
    case block

    /// An inline box. Its children are inline-level.
    case inline

    /// A run of text, with the text as the document has it.
    case text(String)
  }

  var kind: Kind

  /// The styled node that generated the box, or nil for an anonymous box.
  var node: StyledNodeID?

  /// The computed style. An anonymous box inherits from the box it is in.
  var style: ComputedStyle

  var children: [Box] = []

  /// What a replaced element's box shows (an image), or nil for any other
  /// box. A replaced box has no children: its content box is the image.
  var replaced: ReplacedContent?

  /// How many columns and rows the box takes as a table cell: `colspan` and
  /// `rowspan`.
  var tableSpan = TableSpan.single

  /// The borders of a table whose borders collapse, or nil for any other box.
  var collapsedBorders: CollapsedBorders?

  /// The `::marker` box of a list item whose `list-style-position` is
  /// `outside`: none, or one. It is not among the children: it is out of
  /// flow, placed beside the item's first line box once the item is laid
  /// out (see ``OutsideMarker``). An array because a struct cannot hold
  /// an optional of itself.
  var outsideMarkers: [Box] = []

  /// The `text-overflow` of the block container an anonymous block is in,
  /// for its lines, or nil when it has none or the box is not anonymous.
  var lineOverflow: LineOverflow?

  /// The element an anonymous block is in, whose style its text marks have,
  /// or nil when the box is not one.
  var enclosingNode: StyledNodeID?

  /// How many lines show in a line-clamp container, or nil in any other box.
  var lineClamp: Int?

  /// Whether this is the root element's box.
  var isRoot = false

  /// Whether the box is an HTML `fieldset` element's, whose contents HTML
  /// lays out in an anonymous fieldset content box.
  var isFieldset = false

  /// A fieldset's rendered legend: none, or one. It is not among the
  /// children, which are the anonymous fieldset content box's: it is laid
  /// out over the fieldset's top border (see ``RenderedLegend``). An array
  /// because a struct cannot hold an optional of itself.
  var renderedLegends: [Box] = []

  /// Whether the box is a fieldset's rendered legend.
  var isRenderedLegend = false

  /// Whether the box is a flex item: an in-flow child of a flex container,
  /// which lays out its contents in a formatting context of its own.
  var isFlexItem = false

  /// Whether the box lays out its in-flow children as flex items.
  var isFlexContainer: Bool {
    if case .box(_, .flex, _) = style.display { return true }
    return false
  }

  /// Whether the box is a grid item: an in-flow child of a grid container,
  /// which lays out its contents in a formatting context of its own.
  var isGridItem = false

  /// Whether the box lays out its in-flow children as grid items.
  var isGridContainer: Bool {
    if case .box(_, .grid, _) = style.display { return true }
    return false
  }

  /// Whether the box is a table (`table` or `inline-table`).
  var isTable: Bool {
    if case .box(_, .table, _) = style.display { return true }
    return false
  }

  /// The table part the box is, or nil when it is none. A text box carries
  /// its parent's style, so it is never one itself.
  var tablePart: DisplayInternal? {
    if case .text = kind { return nil }
    if case .layoutInternal(let part) = style.display { return part }
    return nil
  }

  /// False on every piece but the first of an inline box that was split
  /// around a block: only the first piece has the box's left margin, border,
  /// and padding.
  var hasStartEdge = true

  /// False on every piece but the last of an inline box that was split
  /// around a block: only the last piece has the box's right margin, border,
  /// and padding.
  var hasEndEdge = true

  /// Whether the box is block-level and in normal flow: what makes a block
  /// container's children block-level boxes rather than inline content.
  var isInFlowBlockLevel: Bool { kind == .block && !isOutOfFlow }

  /// Whether the box floats.
  ///
  /// [CSS 2, section 9.7](https://drafts.csswg.org/css2/#dis-pos-flo): the
  /// root element and absolutely positioned boxes do not float, and a
  /// float's `display` is blockified, which Style has done (and
  /// ``BoxTreeBuilder`` does again for trees that did not come from Style).
  /// A text box carries its parent's style, so it is never a float itself.
  var isFloat: Bool {
    if isRoot || style.float == .none || isAbsolutelyPositioned { return false }
    if case .text = kind { return false }
    return true
  }

  /// Whether the box is absolutely positioned: `position` is `absolute` or
  /// `fixed`.
  ///
  /// [CSS 2, section 9.6](https://drafts.csswg.org/css2/#absolute-positioning):
  /// "In the absolute positioning model, a box is explicitly offset with
  /// respect to its containing block. It is removed from the normal flow
  /// entirely (it has no impact on later siblings)." The root element is
  /// laid out in flow whatever its `position`: it has nothing to be out of.
  var isAbsolutelyPositioned: Bool {
    if isRoot { return false }
    if case .text = kind { return false }
    return style.position == .absolute || style.position == .fixed
  }

  /// Whether the box is taken out of normal flow: it floats or is
  /// absolutely positioned.
  var isOutOfFlow: Bool { isFloat || isAbsolutelyPositioned }

  var isAnonymous: Bool { node == nil }

  /// Whether the box is text that white space collapsing would remove
  /// entirely were it alone on a line: nothing but collapsible white space.
  ///
  /// [CSS Text 3, section 4.1.1](https://drafts.csswg.org/css-text-3/#white-space-phase-1)
  var isCollapsibleWhiteSpace: Bool {
    guard case .text(let text) = kind else { return false }
    return WhiteSpace.collapsesAway(text, under: style.whiteSpaceCollapse)
  }

  /// Whether the box is collapsible white space or out of flow: what may sit
  /// between two blocks without making a box of its own there.
  var isCollapsibleWhiteSpaceOrOutOfFlow: Bool { isCollapsibleWhiteSpace || isOutOfFlow }

  /// Whether the box starts a new block formatting context for its contents.
  ///
  /// [CSS 2, section 9.4.1](https://drafts.csswg.org/css2/#block-formatting)
  /// and [CSS Display 4, section 2.2 (`flow-root`)](https://drafts.csswg.org/css-display-4/#valdef-display-flow-root).
  /// The root element's box is counted too, since its margins never collapse
  /// ([CSS 2, section 8.3.1](https://drafts.csswg.org/css2/#collapsing-margins)).
  var establishesBlockFormattingContext: Bool {
    // Section 9.4.1: "Floats, absolutely positioned elements, block
    // containers (such as inline-blocks, table-cells, and table-captions)
    // that are not block boxes, and block boxes with 'overflow' other than
    // 'visible' (except when that value has been propagated to the
    // viewport) establish new block formatting contexts for their
    // contents."
    if isRoot || isFlexItem || isGridItem || kind == .atomicInline || isOutOfFlow { return true }
    // A replaced element holds no boxes, but section 9.5 has a block-level
    // one keep off floats as a box that establishes a block formatting
    // context does.
    if replaced != nil { return true }
    // A table cell or caption is a block container of its own (CSS 2,
    // section 17.4 and 17.5).
    if tablePart == .tableCell || tablePart == .tableCaption { return true }
    if style.overflowX != .visible || style.overflowY != .visible { return true }
    // Layout containment makes an independent formatting context (CSS
    // Containment 2, section 3.3). A text box carries its parent's style.
    if style.containsLayout, kind == .block || kind == .atomicInline { return true }
    if case .box(_, let inside, _) = style.display, inside != .flow { return true }
    // HTML, section 15.3.13: a fieldset "is expected to establish a new
    // block formatting context", and its rendered legend "is expected to
    // establish a new formatting context for its contents".
    if isFieldset || isRenderedLegend { return true }
    return false
  }
}
