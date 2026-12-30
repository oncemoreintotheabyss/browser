import StyleOutput

extension ComputedStyle {
  /// Whether `width`, `min-width`, or `max-width` is `min-content`,
  /// `max-content`, or `fit-content`, so the box's intrinsic widths are
  /// needed to resolve it.
  var hasIntrinsicWidthKeyword: Bool {
    [width, minWidth, PreferredSize(maxWidth)].contains { size in
      switch size {
      case .fitContent, .maxContent, .minContent: true
      case .auto, .lengthPercentage, .stretch: false
      }
    }
  }
}

extension PreferredSize {
  /// A `max-width` read as the preferred size it limits to; `none` is
  /// `auto`.
  init(_ maximum: MaximumSize) {
    switch maximum {
    case .fitContent: self = .fitContent
    case .lengthPercentage(let value): self = .lengthPercentage(value)
    case .maxContent: self = .maxContent
    case .minContent: self = .minContent
    case .none: self = .auto
    case .stretch: self = .stretch
    }
  }
}

extension BlockWidth {
  /// The rules for `box`, with its intrinsic widths worked out once, and
  /// only when `needsContents` or a sizing keyword asks for them.
  init(
    box: Box,
    edges: BoxEdges,
    containingBlock: ContainingBlock,
    measurer: StyledTextMeasurer,
    needsContents: Bool = false
  ) {
    self.init(style: box.style, edges: edges, containingBlock: containingBlock)
    guard needsContents || box.style.hasIntrinsicWidthKeyword else { return }
    let sizes = IntrinsicWidths(measurer: measurer, containingBlockWidth: containingBlock.width)
      .contentSizes(of: box)
    contents = { sizes }
  }
}
