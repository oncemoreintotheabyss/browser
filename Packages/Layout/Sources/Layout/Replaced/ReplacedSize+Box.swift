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
    func contentWidth(_ value: LengthPercentage?) -> Double? {
      guard let value, containingBlock != nil || !value.hasPercentage else { return nil }
      return widths.contentWidth(value)
    }
    let limits = Limits(
      minimumWidth: contentWidth(style.minWidth.lengthPercentage) ?? 0,
      maximumWidth: contentWidth(style.maxWidth.lengthPercentage) ?? .infinity,
      minimumHeight: heights.minimum,
      maximumHeight: heights.maximum ?? .infinity
    )
    self.init(
      width: contentWidth(style.width.lengthPercentage),
      height: heights.specified,
      natural: Natural(content),
      limits: limits
    )
  }
}
