extension PropertyRegistry {
  /// The flow-relative property names (CSS Logical Properties 1), which
  /// Style maps onto the physical longhands `StyleOutput` carries.
  ///
  /// One entry per line, in alphabetical order.
  static let flowRelativeDefinitions: [String: PropertyDefinition] = [
    "block-size": SizeProperties.blockSize,
    "border-block": BorderProperties.axis(.blockStart, .blockEnd),
    "border-block-color": SpacingProperties.blockPair(
      LogicalProperty.borderColor, ValueGrammar.color),
    "border-block-end": BorderProperties.logicalSide(.blockEnd),
    "border-block-end-color": .logical(.borderColor(.blockEnd), ValueGrammar.color),
    "border-block-end-style": .logical(.borderStyle(.blockEnd), ValueGrammar.lineStyle),
    "border-block-end-width": .logical(.borderWidth(.blockEnd), ValueGrammar.lineWidth),
    "border-block-start": BorderProperties.logicalSide(.blockStart),
    "border-block-start-color": .logical(.borderColor(.blockStart), ValueGrammar.color),
    "border-block-start-style": .logical(.borderStyle(.blockStart), ValueGrammar.lineStyle),
    "border-block-start-width": .logical(.borderWidth(.blockStart), ValueGrammar.lineWidth),
    "border-block-style": SpacingProperties.blockPair(
      LogicalProperty.borderStyle, ValueGrammar.lineStyle),
    "border-block-width": SpacingProperties.blockPair(
      LogicalProperty.borderWidth, ValueGrammar.lineWidth),
    "border-inline": BorderProperties.axis(.inlineStart, .inlineEnd),
    "border-inline-color": SpacingProperties.inlinePair(
      LogicalProperty.borderColor, ValueGrammar.color),
    "border-inline-end": BorderProperties.logicalSide(.inlineEnd),
    "border-inline-end-color": .logical(.borderColor(.inlineEnd), ValueGrammar.color),
    "border-inline-end-style": .logical(.borderStyle(.inlineEnd), ValueGrammar.lineStyle),
    "border-inline-end-width": .logical(.borderWidth(.inlineEnd), ValueGrammar.lineWidth),
    "border-inline-start": BorderProperties.logicalSide(.inlineStart),
    "border-inline-start-color": .logical(.borderColor(.inlineStart), ValueGrammar.color),
    "border-inline-start-style": .logical(.borderStyle(.inlineStart), ValueGrammar.lineStyle),
    "border-inline-start-width": .logical(.borderWidth(.inlineStart), ValueGrammar.lineWidth),
    "border-inline-style": SpacingProperties.inlinePair(
      LogicalProperty.borderStyle, ValueGrammar.lineStyle),
    "border-inline-width": SpacingProperties.inlinePair(
      LogicalProperty.borderWidth, ValueGrammar.lineWidth),
    "inline-size": SizeProperties.inlineSize,
    "inset-block": SpacingProperties.blockPair(LogicalProperty.inset, SpacingProperties.insetValue),
    "inset-block-end": .logical(.inset(.blockEnd), SpacingProperties.insetValue),
    "inset-block-start": .logical(.inset(.blockStart), SpacingProperties.insetValue),
    "inset-inline": SpacingProperties.inlinePair(
      LogicalProperty.inset, SpacingProperties.insetValue),
    "inset-inline-end": .logical(.inset(.inlineEnd), SpacingProperties.insetValue),
    "inset-inline-start": .logical(.inset(.inlineStart), SpacingProperties.insetValue),
    "margin-block": SpacingProperties.blockPair(
      LogicalProperty.margin, SpacingProperties.marginValue),
    "margin-block-end": .logical(.margin(.blockEnd), SpacingProperties.marginValue),
    "margin-block-start": .logical(.margin(.blockStart), SpacingProperties.marginValue),
    "margin-inline": SpacingProperties.inlinePair(
      LogicalProperty.margin, SpacingProperties.marginValue),
    "margin-inline-end": .logical(.margin(.inlineEnd), SpacingProperties.marginValue),
    "margin-inline-start": .logical(.margin(.inlineStart), SpacingProperties.marginValue),
    "max-block-size": SizeProperties.maxBlockSize,
    "max-inline-size": SizeProperties.maxInlineSize,
    "min-block-size": SizeProperties.minBlockSize,
    "min-inline-size": SizeProperties.minInlineSize,
    "overflow-block": BoxProperties.overflowBlock,
    "overflow-clip-margin-block": OverflowClipMarginProperties.overflowClipMarginBlock,
    "overflow-clip-margin-block-end": OverflowClipMarginProperties.logical(.blockEnd),
    "overflow-clip-margin-block-start": OverflowClipMarginProperties.logical(.blockStart),
    "overflow-clip-margin-inline": OverflowClipMarginProperties.overflowClipMarginInline,
    "overflow-clip-margin-inline-end": OverflowClipMarginProperties.logical(.inlineEnd),
    "overflow-clip-margin-inline-start": OverflowClipMarginProperties.logical(.inlineStart),
    "overflow-inline": BoxProperties.overflowInline,
    "overscroll-behavior-block": OverscrollProperties.overscrollBehaviorBlock,
    "overscroll-behavior-inline": OverscrollProperties.overscrollBehaviorInline,
    "padding-block": SpacingProperties.blockPair(
      LogicalProperty.padding, SpacingProperties.paddingValue),
    "padding-block-end": .logical(.padding(.blockEnd), SpacingProperties.paddingValue),
    "padding-block-start": .logical(.padding(.blockStart), SpacingProperties.paddingValue),
    "padding-inline": SpacingProperties.inlinePair(
      LogicalProperty.padding, SpacingProperties.paddingValue),
    "padding-inline-end": .logical(.padding(.inlineEnd), SpacingProperties.paddingValue),
    "padding-inline-start": .logical(.padding(.inlineStart), SpacingProperties.paddingValue),
    "scroll-margin-block": ScrollMarginProperties.scrollMarginBlock,
    "scroll-margin-block-end": ScrollMarginProperties.logical(.blockEnd),
    "scroll-margin-block-start": ScrollMarginProperties.logical(.blockStart),
    "scroll-margin-inline": ScrollMarginProperties.scrollMarginInline,
    "scroll-margin-inline-end": ScrollMarginProperties.logical(.inlineEnd),
    "scroll-margin-inline-start": ScrollMarginProperties.logical(.inlineStart),
    "scroll-padding-block": ScrollPaddingProperties.scrollPaddingBlock,
    "scroll-padding-block-end": ScrollPaddingProperties.logical(.blockEnd),
    "scroll-padding-block-start": ScrollPaddingProperties.logical(.blockStart),
    "scroll-padding-inline": ScrollPaddingProperties.scrollPaddingInline,
    "scroll-padding-inline-end": ScrollPaddingProperties.logical(.inlineEnd),
    "scroll-padding-inline-start": ScrollPaddingProperties.logical(.inlineStart),
  ]
}
