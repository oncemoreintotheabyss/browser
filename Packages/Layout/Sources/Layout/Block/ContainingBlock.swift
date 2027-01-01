import StyleOutput

/// The rectangle a box's percentages and `auto` values are resolved against:
/// for a box in normal flow, the content box of the nearest block container
/// ancestor, and for the root element, the viewport.
///
/// [CSS 2, section 10.1](https://drafts.csswg.org/css2/#containing-block-details)
struct ContainingBlock: Hashable, Sendable {
  /// The width, which is always known by the time a box inside is laid out.
  var width: Double

  /// The height when it does not depend on the contents, and nil when it
  /// does (`height: auto`). Percentage heights only resolve against a
  /// height that is known
  /// ([CSS 2, section 10.5](https://drafts.csswg.org/css2/#the-height-property)).
  var height: Double?

  /// The `direction` of the box that forms the containing block, which
  /// decides the side an over-constrained box gives way on.
  var direction: Direction

  /// The `text-align` of the box that forms the containing block, for the
  /// values that align the blocks in it.
  var textAlign = TextAlign.start

  /// In quirks mode, what a percentage `height` resolves against when
  /// `height` is nil: the height of the nearest ancestor the percentage
  /// height calculation quirk stops at, or nil when that one has no
  /// definite height either. Nil outside quirks mode, and for containing
  /// blocks the quirk's walk does not go through (see
  /// ``PercentageHeightQuirk``).
  var quirkHeight: Double?

  /// The width and height a box with a size of `stretch` fills, when they
  /// are not the containing block's own: the space between an absolutely
  /// positioned box's insets, or the rows of a grid item, whose
  /// percentages do not resolve against them.
  var stretchWidth: Double?
  var stretchHeight: Double?

  /// Whether the top and bottom margins of a child in normal flow count as
  /// 0 for a `stretch` height, because they would collapse with the margins
  /// of the box that forms the containing block, did its height not keep
  /// them apart.
  ///
  /// [CSS Box Sizing 4, section 6.1](https://drafts.csswg.org/css-sizing-4/#stretch-fit-sizing)
  var ignoresTopMargin = false
  var ignoresBottomMargin = false

  /// The containing block for `box`: one that is not in normal flow, or is
  /// inline-level, has margins that collapse with nothing.
  func seen(by box: Box) -> ContainingBlock {
    guard box.isOutOfFlow || box.kind == .atomicInline else { return self }
    var block = self
    block.textAlign = .start
    block.ignoresTopMargin = false
    block.ignoresBottomMargin = false
    return block
  }
}
