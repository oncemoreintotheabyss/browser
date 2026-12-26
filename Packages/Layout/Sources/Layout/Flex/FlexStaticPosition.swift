import StyleOutput

/// Where an absolutely positioned child of a flex container goes in the
/// container's content box when its insets are `auto`.
///
/// [CSS Flexible Box Layout 1, section 4.1](https://drafts.csswg.org/css-flexbox-1/#abspos-items):
/// "The static position of an absolutely-positioned child of a flex
/// container is determined such that the child is positioned as if it were
/// the sole flex item in the flex container, assuming both the child and
/// the flex container were fixed-size boxes of their used size. For this
/// purpose, auto margins are treated as zero."
///
/// The content box is the static-position rectangle
/// ([CSS Positioned Layout 3, section 4.1](https://drafts.csswg.org/css-position-3/#staticpos-rect)),
/// and the child goes at its start, center, or end on each axis: on the
/// main axis where `justify-content` would put a sole item (a distribution
/// falls back to the start for `space-between` and `stretch`, to the center
/// for the others), and across where its `align-self` would.
struct FlexStaticPosition {
  let container: ComputedStyle
  let child: ComputedStyle

  /// The alignment on the horizontal and the vertical axis.
  var alignment: (horizontal: StaticAlignment, vertical: StaticAlignment) {
    let axes = FlexAxes(container: container)
    let main = physical(
      mainAlignment(container.justifyContent, axes), reversed: axes.isMainReversed)
    let cross =
      selfAlignment(isCrossHorizontal: !axes.isMainHorizontal)
      ?? physical(crossAlignment, reversed: axes.isCrossReversed)
    return axes.isMainHorizontal ? (main, cross) : (cross, main)
  }

  /// Where the child goes instead on an axis whose alignment is `safe`, when it overflows: the
  /// axis's start by the writing mode (CSS Box Alignment 3, section 4.4); nil on an axis whose
  /// alignment is not `safe`.
  var overflowAlignment: (horizontal: StaticAlignment?, vertical: StaticAlignment?) {
    let axes = FlexAxes(container: container)
    let isMainSafe = container.justifyContent.overflow == .safe
    let main =
      isMainSafe
      ? physical(mainAlignment(ContentDistribution(.start), axes), reversed: axes.isMainReversed)
      : nil
    let isWrapReverse = container.flexWrap == .wrapReverse
    let cross =
      resolvedAlignSelf.overflow == .safe
      ? physical(isWrapReverse ? .end : .start, reversed: axes.isCrossReversed) : nil
    return axes.isMainHorizontal ? (main, cross) : (cross, main)
  }

  /// `self-start` and `self-end` across, which follow the child's own
  /// writing mode and direction rather than the container's (CSS Box
  /// Alignment 3, section 4.2): nil for any other value.
  private func selfAlignment(isCrossHorizontal: Bool) -> StaticAlignment? {
    let value = selfOrItems
    guard value == .selfStart || value == .selfEnd else { return nil }
    let isReversed = Self.isStartAtPhysicalEnd(of: child, horizontally: isCrossHorizontal)
    return physical(value == .selfStart ? .start : .end, reversed: isReversed)
  }

  /// Whether a box's start on a physical axis is at the right or the
  /// bottom ([CSS Writing Modes 4, section 3.2](https://drafts.csswg.org/css-writing-modes-4/#block-flow)).
  static func isStartAtPhysicalEnd(of style: ComputedStyle, horizontally: Bool) -> Bool {
    let isInlineReversed =
      (style.direction == .rightToLeft) != (style.writingMode == .sidewaysLeftToRight)
    switch style.writingMode {
    case .horizontalTopToBottom: return horizontally && isInlineReversed
    case .verticalRightToLeft, .sidewaysRightToLeft: return horizontally || isInlineReversed
    default: return !horizontally && isInlineReversed
    }
  }

  /// On the main axis, from the main start.
  private func mainAlignment(_ value: ContentDistribution, _ axes: FlexAxes) -> StaticAlignment {
    switch value.keyword {
    case .center, .spaceAround, .spaceEvenly: return .center
    default:
      let isDirectionReverse =
        container.flexDirection == .rowReverse || container.flexDirection == .columnReverse
      let isEnd = ContentPlacement.isFlexEnd(value, reversed: isDirectionReverse, axes: axes)
      return isEnd ? .end : .start
    }
  }

  /// Across, from the cross start: `align-self`, `auto` taking the
  /// container's `align-items`. `start` and `end` follow the writing mode,
  /// whose start is the cross start unless `wrap-reverse` swaps them.
  /// The baselines take their fallbacks, `safe start` and `safe end` (CSS
  /// Box Alignment 3, section 4.2).
  private var crossAlignment: StaticAlignment {
    let isWrapReverse = container.flexWrap == .wrapReverse
    switch selfOrItems {
    case .center: return .center
    case .flowEnd: return .end
    case .end, .lastBaseline, .selfEnd: return isWrapReverse ? .start : .end
    case .baseline, .start, .selfStart: return isWrapReverse ? .end : .start
    default: return .start
    }
  }

  /// The child's `align-self` keyword, `auto` taking the container's
  /// `align-items`.
  private var selfOrItems: ItemAlignmentKeyword {
    resolvedAlignSelf.keyword
  }

  private var resolvedAlignSelf: ItemAlignment {
    child.alignSelf.keyword == .auto ? container.alignItems : child.alignSelf
  }

  /// A logical alignment on an axis whose start may be at its physical end.
  private func physical(_ alignment: StaticAlignment, reversed: Bool) -> StaticAlignment {
    guard reversed else { return alignment }
    switch alignment {
    case .center: return .center
    case .end: return .start
    case .start: return .end
    }
  }
}
