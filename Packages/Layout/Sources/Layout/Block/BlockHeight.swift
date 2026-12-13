import StyleOutput

/// What a block-level box's `height`, `min-height`, and `max-height` come to,
/// as content-box heights.
///
/// [CSS 2, section 10.5](https://drafts.csswg.org/css2/#the-height-property),
/// [section 10.6.3](https://drafts.csswg.org/css2/#normal-block), and
/// [section 10.7](https://drafts.csswg.org/css2/#min-max-heights).
struct BlockHeight: Hashable, Sendable {
  /// The height `height` asks for, or nil when it is `auto` or behaves as
  /// `auto`.
  ///
  /// Section 10.5, on a percentage: "If the height of the containing block
  /// is not specified explicitly (i.e., it depends on content height), and
  /// this element is not absolutely positioned, the used height is
  /// calculated as if 'auto' was specified." Margin collapsing treats such a
  /// height as `auto` too, as CSS 2.1 said in so many words ("the value
  /// computes to 'auto'") and as browsers do. The sizing keywords
  /// (`min-content` and the others) also behave
  /// as `auto` on the block axis
  /// ([CSS Box Sizing 3, section 3.1](https://drafts.csswg.org/css-sizing-3/#preferred-size-properties)).
  var specified: Double?

  /// The height `min-height` asks for; 0 for `auto`.
  var minimum: Double

  /// The height `max-height` asks for, or nil for no limit.
  var maximum: Double?

  /// Whether the computed value of `height` is zero, for the margin
  /// collapsing rule that asks for "zero or 'auto' computed 'height'".
  var isComputedZero: Bool

  /// Whether the computed value of `min-height` is zero. `auto` counts: it
  /// is 0 for a block in normal flow.
  var isMinimumComputedZero: Bool

  /// Whether size containment makes an `auto` height that of a box with
  /// no contents: 0.
  var ignoresContents: Bool

  init(style: ComputedStyle, edges: BoxEdges, containingBlock: ContainingBlock) {
    let extra = style.boxSizing == .borderBox ? edges.vertical : 0
    func contentHeight(_ value: LengthPercentage?, basis: Double?) -> Double? {
      guard let value else { return nil }
      // Section 10.7: a percentage against a height that depends on content
      // "is treated as '0' (for 'min-height') or 'none' (for 'max-height')",
      // which is what nil comes to at both uses below.
      if value.hasPercentage, basis == nil { return nil }
      return max(0, value.resolved(against: basis ?? 0) - extra)
    }
    let heightBasis =
      containingBlock.height
      ?? (PercentageHeightQuirk.applies(to: style) ? containingBlock.quirkHeight : nil)
    specified = contentHeight(style.height.lengthPercentage, basis: heightBasis)
    minimum = contentHeight(style.minHeight.lengthPercentage, basis: containingBlock.height) ?? 0
    maximum = contentHeight(style.maxHeight.lengthPercentage, basis: containingBlock.height)
    isComputedZero = style.height.lengthPercentage.map(Self.isZero) ?? false
    isMinimumComputedZero = style.minHeight.lengthPercentage.map(Self.isZero) ?? true
    ignoresContents = style.containsHeight
  }

  /// Whether a computed value is zero whatever it is resolved against.
  private static func isZero(_ value: LengthPercentage) -> Bool {
    value.resolved(against: 0) == 0 && value.resolved(against: 100) == 0
  }

  /// The used content height, given the height the contents come to.
  ///
  /// Section 10.7: "The tentative used height is calculated (without
  /// 'min-height' and 'max-height') [...]. If this tentative height is
  /// greater than 'max-height', the rules above are applied again, but this
  /// time using the value of 'max-height' as the computed value for
  /// 'height'. If the resulting height is smaller than 'min-height', the
  /// rules above are applied again, but this time using the value of
  /// 'min-height' as the computed value for 'height'."
  func used(contentHeight: Double) -> Double {
    var height = specified ?? (ignoresContents ? 0 : contentHeight)
    if let maximum, height > maximum {
      height = maximum
    }
    if height < minimum {
      height = minimum
    }
    return height
  }

  /// The same `height` with no `min-height` or `max-height`, as a
  /// fieldset's anonymous content box takes it.
  ///
  /// [HTML, section 15.3.13](https://html.spec.whatwg.org/multipage/rendering.html#anonymous-fieldset-content-box)
  var withoutLimits: BlockHeight {
    var height = self
    height.minimum = 0
    height.maximum = nil
    return height
  }

  /// The same heights less a fieldset's legend where it spills past the
  /// top border.
  ///
  /// [HTML, section 15.3.13](https://html.spec.whatwg.org/multipage/rendering.html#the-fieldset-and-legend-elements):
  /// "For the purpose of calculating the used 'block-size', if the computed
  /// 'block-size' is not 'auto', the space allocated for the rendered
  /// legend's margin box that spills out past the border, if any, is
  /// expected to be subtracted from the 'block-size'. If the content box's
  /// block-size would be negative, then let the content box's block-size be
  /// zero instead." `min-height` and `max-height` lose it too, so that the
  /// spill counts as border whatever the height is limited by.
  func shortened(by spill: Double) -> BlockHeight {
    var height = self
    height.specified = specified.map { max(0, $0 - spill) }
    height.minimum = max(0, minimum - spill)
    height.maximum = maximum.map { max(0, $0 - spill) }
    return height
  }

  /// The height the box's children resolve their percentage heights
  /// against: known when `height` is not `auto`, and nil otherwise.
  var forChildren: Double? {
    specified == nil ? nil : used(contentHeight: 0)
  }
}
