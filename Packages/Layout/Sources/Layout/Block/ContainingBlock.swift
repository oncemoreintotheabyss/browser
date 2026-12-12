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

  /// In quirks mode, what a percentage `height` resolves against when
  /// `height` is nil: the height of the nearest ancestor the percentage
  /// height calculation quirk stops at, or nil when that one has no
  /// definite height either. Nil outside quirks mode, and for containing
  /// blocks the quirk's walk does not go through (see
  /// ``PercentageHeightQuirk``).
  var quirkHeight: Double?
}
