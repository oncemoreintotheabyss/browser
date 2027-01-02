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
  ///
  /// A ratio given by `aspect-ratio` without `auto` is that of the box
  /// `box-sizing` names, so under `border-box` the sizes worked with include
  /// padding and border, which are taken off at the end.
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
    var natural = Natural(content, containedBy: style)
    let sizesBorderBox = natural.prefer(style.aspectRatio) && style.boxSizing == .borderBox
    let across = sizesBorderBox ? edges.horizontal : 0
    let down = sizesBorderBox ? edges.vertical : 0
    natural.width = natural.width.map { $0 + across }
    natural.height = natural.height.map { $0 + down }
    self.init(
      width: contentWidth(style.width).map { $0 + across },
      height: heights.specified.map { $0 + down },
      natural: natural,
      limits: Limits(
        minimumWidth: (contentWidth(style.minWidth) ?? 0) + across,
        maximumWidth: (contentWidth(PreferredSize(style.maxWidth)) ?? .infinity) + across,
        minimumHeight: heights.minimum + down,
        maximumHeight: (heights.maximum ?? .infinity) + down)
    )
    width = max(0, width - across)
    height = max(0, height - down)
  }
}

extension ReplacedSize.Natural {
  /// Takes the ratio `aspect-ratio` prefers, and answers whether it took the place of the
  /// content's own, or of having none to go by.
  ///
  /// [CSS Sizing 4, section 4.2](https://drafts.csswg.org/css-sizing-4/#aspect-ratio-automatic):
  /// "its automatic sizes are calculated the same as for a replaced element with a natural
  /// aspect ratio and no natural size in that axis", so the natural height gives way to the
  /// width and the ratio.
  mutating func prefer(_ aspectRatio: AspectRatio) -> Bool {
    guard case .ratio = aspectRatio, let given = aspectRatio.specifiedRatio else {
      ratio = aspectRatio.preferredRatio(natural: ratio)
      return false
    }
    ratio = given
    if width != nil { height = nil }
    return true
  }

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
