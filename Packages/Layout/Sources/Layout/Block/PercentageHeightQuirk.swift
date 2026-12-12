import StyleOutput

/// The percentage height calculation quirk.
///
/// [Quirks Mode, section 3.5](https://quirks.spec.whatwg.org/#the-percentage-height-calculation-quirk):
/// "In quirks mode, for the purpose of calculating the height of an
/// element element, if the computed value of the position property of
/// element is relative or static, the specified value for the height
/// property of element is a <percentage>, and element does not have a
/// computed value of the display property that is table-row,
/// table-row-group, table-header-group, table-footer-group, table-cell or
/// table-caption, the containing block of element must be calculated using
/// the following algorithm, aborting on the first step that returns a
/// value:
///
/// 1. Let element be the nearest ancestor containing block of element, if
///    there is one. Otherwise, return the initial containing block.
/// 2. If element has a computed value of the display property that is
///    table-cell, then return a UA-defined value.
/// 3. If element has a computed value of the height property that is not
///    auto, then return element.
/// 4. If element has a computed value of the position property that is
///    absolute, or if element is a not a block container or a table
///    wrapper box, then return element.
/// 5. Jump to the first step."
///
/// The walk is done on the way down: each containing block carries the
/// height the walk would end at (`ContainingBlock.quirkHeight`). Step 3
/// reads "not auto" as a height that is definite for percentages, so a
/// stretched flex item, whose height is definite though `auto`, ends the
/// walk too, as in browsers. A table cell ends it with no height.
enum PercentageHeightQuirk {
  /// Whether the quirk applies to a box with this style: `position` is
  /// `static` or `relative`, and it is no table part (columns included,
  /// which have no height anyway).
  static func applies(to style: ComputedStyle) -> Bool {
    if case .layoutInternal = style.display { return false }
    return style.position == .static || style.position == .relative
  }

  /// The quirk height for the children of `box`, in quirks mode, whose
  /// containing block is `containingBlock` and whose own height for its
  /// children is `forChildren`: that height when definite (step 3), else
  /// the walk goes on through a block container that is not absolutely
  /// positioned (step 4), and ends with no height anywhere else.
  static func height(
    forChildrenOf box: Box, forChildren: Double?, in containingBlock: ContainingBlock
  ) -> Double? {
    if let forChildren { return forChildren }
    let isBlockContainer =
      !box.isFlexContainer && !box.isGridContainer && !box.isTable && box.replaced == nil
    guard isBlockContainer, !box.isAbsolutelyPositioned, box.tablePart == nil else { return nil }
    return containingBlock.quirkHeight
  }
}
