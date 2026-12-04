import DisplayList
import StyleOutput

/// How far relative positioning moves a box from where normal flow put it.
///
/// [CSS 2, section 9.4.3](https://drafts.csswg.org/css2/#relative-positioning):
/// "Once a box has been laid out according to the normal flow or floated,
/// it may be shifted relative to this position. [...] Offsetting a box (B1)
/// in this way has no effect on the box (B2) that follows". So the offset
/// is applied to the box's fragment once it is placed, and to nothing else.
enum RelativeOffset {
  /// The offset of a box with `style` in `containingBlock`, or zero when the
  /// box is not relatively positioned. Sticky positioning is laid out as
  /// static: it needs a scroll position.
  static func of(_ style: ComputedStyle, in containingBlock: ContainingBlock) -> Point {
    guard style.position == .relative else { return .zero }
    return Point(
      x: horizontal(style, in: containingBlock),
      y: vertical(style, in: containingBlock)
    )
  }

  /// "If both left and right are auto (their initial values), the used
  /// values are 0 [...]. If left is auto, its used value is minus the value
  /// of right [...]. If right is specified as auto, its used value is minus
  /// the value of left. If neither left nor right is auto, the position is
  /// over-constrained, and one of them has to be ignored. If the direction
  /// property of the containing block is ltr, the value of left wins and
  /// right becomes -left. If direction of the containing block is rtl, right
  /// wins and left is ignored." Percentages refer to the containing block's
  /// width.
  private static func horizontal(_ style: ComputedStyle, in containingBlock: ContainingBlock)
    -> Double
  {
    let left = style.left.lengthPercentage?.resolved(against: containingBlock.width)
    let right = style.right.lengthPercentage?.resolved(against: containingBlock.width)
    switch (left, right) {
    case (nil, nil): return 0
    case (nil, .some(let right)): return -right
    case (.some(let left), nil): return left
    case (.some(let left), .some(let right)):
      return containingBlock.direction == .rightToLeft ? -right : left
    }
  }

  /// "If both are auto, their used values are both 0. If one of them is
  /// auto, it becomes the negative of the other. If neither is auto, bottom
  /// is ignored". Percentages refer to the containing block's height; when
  /// that depends on the contents they behave as `auto`, as browsers do and
  /// as percentage heights do (section 10.5).
  private static func vertical(_ style: ComputedStyle, in containingBlock: ContainingBlock)
    -> Double
  {
    let top = resolvedVertical(style.top, in: containingBlock)
    let bottom = resolvedVertical(style.bottom, in: containingBlock)
    if let top { return top }
    if let bottom { return -bottom }
    return 0
  }

  private static func resolvedVertical(
    _ value: LengthPercentageOrAuto,
    in containingBlock: ContainingBlock
  ) -> Double? {
    guard let value = value.lengthPercentage else { return nil }
    if value.hasPercentage, containingBlock.height == nil { return nil }
    return value.resolved(against: containingBlock.height ?? 0)
  }
}
