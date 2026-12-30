import StyleOutput

extension ReplacedSize {
  /// The content-box size of a replaced box in `containingBlock`, from its
  /// `width`, `height`, and their minimums and maximums.
  ///
  /// With no containing block, for intrinsic widths, a percentage counts
  /// as `auto` (and as no limit), as
  /// [CSS Box Sizing 3, section 5.2.1](https://drafts.csswg.org/css-sizing-3/#cyclic-percentage-contribution)
  /// has it for percentages that would make the result cyclic. Heights are
  /// the exception when the containing block's height is definite anyway
  /// (`definiteHeight`, a stretched flex item's): they resolve against it.
  /// A width of `stretch` fills the containing block, and without one
  /// behaves as `auto` too.
  init(
    of box: Box,
    content: ReplacedContent,
    edges: BoxEdges,
    in containingBlock: ContainingBlock?,
    definiteHeight: Double? = nil
  ) {
    let style = box.style
    let block =
      containingBlock
      ?? ContainingBlock(width: 0, height: definiteHeight, direction: style.direction)
    let widths = BlockWidth(style: style, edges: edges, containingBlock: block)
    let heights = BlockHeight(style: style, edges: edges, containingBlock: block)
    func contentWidth(_ size: PreferredSize) -> Double? {
      if size == .stretch, containingBlock != nil { return max(0, widths.fitContentAvailable) }
      guard let value = size.lengthPercentage, containingBlock != nil || !value.hasPercentage else {
        return nil
      }
      return widths.contentWidth(value)
    }
    let limits = Limits(
      minimumWidth: contentWidth(style.minWidth) ?? 0,
      maximumWidth: contentWidth(PreferredSize(style.maxWidth)) ?? .infinity,
      minimumHeight: heights.minimum,
      maximumHeight: heights.maximum ?? .infinity
    )
    self.init(
      width: contentWidth(style.width),
      height: heights.specified,
      natural: Natural(content, containedBy: style),
      limits: limits
    )
  }
}

extension ReplacedSize.Natural {
  /// The natural size, less what size containment hides.
  ///
  /// [CSS Containment 2, section 3.2](https://drafts.csswg.org/css-contain-2/#containment-size):
  /// "Replaced elements must be treated as having a natural width and
  /// height of 0 and no natural aspect ratio." With `inline-size` only the
  /// width is 0, and the ratio goes too, since it would bring the width
  /// back.
  init(_ content: ReplacedContent, containedBy style: ComputedStyle) {
    self.init(content)
    if style.containsWidth {
      width = 0
      ratio = nil
    }
    if style.containsHeight {
      height = 0
    }
  }
}
