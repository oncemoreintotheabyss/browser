import Layout
import StyleOutput

/// How a box takes part in painting order: in the normal flow of its
/// stacking context, as a layer of its own that is painted later, or as a
/// stacking context.
struct PaintRole {
  /// Whether the box forms a stacking context.
  ///
  /// [CSS 2, section 9.9.1](https://drafts.csswg.org/css2/#z-index): with an
  /// integer `z-index`, "The box also establishes a new stacking context";
  /// the root element always does.
  /// [CSS Positioned Layout 3, section 2.2](https://drafts.csswg.org/css-position-3/#painting-order):
  /// "Fixed and sticky positioned boxes nonetheless form a stacking
  /// context." [CSS Color 4, section 3.3](https://drafts.csswg.org/css-color-4/#transparency):
  /// "If a box has opacity less than 1, it forms a stacking context for its
  /// children." [CSS Containment 2, section 3.5](https://drafts.csswg.org/css-contain-2/#paint-containment):
  /// a box with paint containment "creates a stacking context", and so does
  /// one with layout containment ([section 3.3](https://drafts.csswg.org/css-contain-2/#containment-layout))
  /// and one with a transform (``BoxTransform``).
  var isStackingContext: Bool

  /// Whether the box is positioned (`position` other than `static`).
  var isPositioned: Bool

  /// The level within the parent stacking context: the integer `z-index`
  /// of a positioned box, and 0 otherwise. CSS Color 4 paints a box with
  /// opacity "as if it were a positioned element with z-index: 0".
  var level: Int

  /// The opacity group to paint the box in, or nil when it is opaque.
  var opacity: Double?

  /// Whether the box is painted apart from the normal flow of its stacking
  /// context: in step 8 or as a child stacking context of
  /// [CSS 2, appendix E.2](https://drafts.csswg.org/css2/#painting-order).
  var isLayer: Bool { isStackingContext || isPositioned }

  init(style: ComputedStyle, kind: BoxFragmentKind, isRoot: Bool) {
    isPositioned = style.position != .static
    var level = 0
    var isStackingContext =
      isRoot
      || PaintContainment.applies(to: kind, style: style)
      || LayoutContainment.applies(to: kind, style: style)
      || BoxTransform.applies(to: kind, style: style)
    if isPositioned, case .integer(let zIndex) = style.zIndex {
      level = zIndex
      isStackingContext = true
    }
    if style.position == .fixed || style.position == .sticky {
      isStackingContext = true
    }
    if style.opacity < 1 {
      opacity = max(0, style.opacity)
      isStackingContext = true
    }
    self.level = level
    self.isStackingContext = isStackingContext
  }

  /// The role of an anonymous box, which has no style of its own that could
  /// make it a layer.
  static let anonymous = Self(style: ComputedStyle(), kind: .block, isRoot: false)
}
