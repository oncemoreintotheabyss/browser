/// One axis of an absolutely positioned box's constraint equation: section
/// 10.3.7 of CSS 2 across, section 10.6.4 down.
///
/// [Section 10.3.7](https://drafts.csswg.org/css2/#abs-non-replaced-width):
///
///     'left' + 'margin-left' + 'border-left-width' + 'padding-left' +
///     'width' + 'padding-right' + 'border-right-width' + 'margin-right' +
///     'right' = width of containing block
///
/// [Section 10.6.4](https://drafts.csswg.org/css2/#abs-non-replaced-height)
/// is the same with 'top', 'height', and 'bottom'. "Start" is left or top
/// and "end" is right or bottom. Every length is resolved already; nil is
/// `auto`. The size is solved apart (see ``AbsoluteBoxLayout``): this works
/// out the rest once it is known.
struct AbsoluteAxis {
  /// The containing block's width or height.
  var containingBlockSize: Double

  var startInset: Double?
  var endInset: Double?
  var marginStart: Double?
  var marginEnd: Double?

  /// Border and padding on both sides.
  var edges: Double

  /// The static position: the distance from the containing block's start
  /// edge to the hypothetical box's start margin edge.
  var staticStart: Double

  /// The distance from the hypothetical box's end margin edge to the
  /// containing block's end edge, for a box placed from its static
  /// position at the end. The two make the static-position rectangle.
  var staticEnd: Double

  /// Where in the static-position rectangle a box whose insets are both
  /// `auto` goes: the end across, when the element that establishes the
  /// static-position containing block is right to left; in a flex
  /// container, wherever the container would align its only item.
  var staticAlignment = StaticAlignment.start

  /// For `safe` alignment, where a box whose insets are both `auto` goes instead when it
  /// overflows the space `staticAlignment` leaves it: the start of the alignment's axis, which
  /// may be its physical end. Nil otherwise.
  var staticOverflowAlignment: StaticAlignment?

  /// Whether the end inset gives way when the equation is over-constrained,
  /// rather than the start inset: always down, and across when the
  /// containing block is left to right.
  var endGivesWay = true

  /// Whether two `auto` margins may share out negative space: down they
  /// may, across they may not.
  var centersWithNegativeMargins = true

  /// The used start inset and margins of a box whose content size is
  /// `size`.
  struct Solution: Hashable, Sendable {
    var start: Double
    var marginStart: Double
    var marginEnd: Double
  }

  /// The size an `auto` size comes to when neither inset is `auto`: rule 5
  /// ("'width' is 'auto', 'left' and 'right' are not 'auto', then solve for
  /// 'width'"), with `auto` margins at 0. Nil when an inset is `auto`.
  var sizeBetweenInsets: Double? {
    guard startInset != nil, endInset != nil else { return nil }
    return max(0, availableSize)
  }

  /// The available width for a shrink-to-fit width: "the available width
  /// is solved for by setting 'right' (in case 1) or 'left' (in case 3) to
  /// 0", with `auto` margins at 0. With both insets `auto`, the static
  /// position stands in for the inset that is set; with both set, a sizing
  /// keyword fills what they leave.
  var availableSize: Double {
    let margins = (marginStart ?? 0) + (marginEnd ?? 0)
    if let startInset, let endInset {
      return containingBlockSize - startInset - endInset - margins - edges
    }
    if startInset == nil, endInset == nil, staticAlignment == .center {
      return 2 * staticHalfDistance - margins - edges
    }
    let inset =
      startInset ?? endInset ?? (staticAlignment == .end ? staticEnd : staticStart)
    return containingBlockSize - inset - margins - edges
  }

  /// The space the insets, or the static position, leave the margin box,
  /// which a size of `stretch` fills.
  var stretchSpace: Double {
    availableSize + (marginStart ?? 0) + (marginEnd ?? 0) + edges
  }

  /// The distance from the containing block's start edge to the center of
  /// the static-position rectangle, which runs from `staticStart` to
  /// `staticEnd`.
  private var staticCenter: Double {
    staticStart + (containingBlockSize - staticStart - staticEnd) / 2
  }

  /// The "half distance" of center alignment: the nearer of the
  /// containing block's edges to the static-position rectangle's center.
  private var staticHalfDistance: Double {
    max(0, min(staticCenter, containingBlockSize - staticCenter))
  }

  /// The space a box whose insets are both `auto` is aligned in, its inset-modified containing
  /// block (CSS Positioned Layout 3, section 4.1): from the static position to the containing
  /// block's far edge, or around the static-position rectangle's center.
  private var staticRegion: (start: Double, size: Double) {
    switch staticAlignment {
    case .start: (staticStart, containingBlockSize - staticStart)
    case .end: (0, containingBlockSize - staticEnd)
    case .center: (staticCenter - staticHalfDistance, 2 * staticHalfDistance)
    }
  }

  /// Where a box of outer size `outer` with `safe` alignment starts when it overflows the space
  /// it is aligned in: at `staticOverflowAlignment` in that space (CSS Box Alignment 3, section
  /// 4.4). Nil when the alignment is not `safe` or the box fits.
  private func safeStart(outer: Double) -> Double? {
    guard let fallback = staticOverflowAlignment else { return nil }
    let region = staticRegion
    guard outer > region.size else { return nil }
    switch fallback {
    case .start: return region.start
    case .center: return region.start + (region.size - outer) / 2
    case .end: return region.start + region.size - outer
    }
  }

  /// The start inset and margins of a box of content size `size`.
  func solved(size: Double) -> Solution {
    guard let startInset, let endInset else {
      // "Otherwise, set 'auto' values for 'margin-left' and 'margin-right'
      // to 0, and pick one of the following six rules that apply." Each
      // places the box by whichever inset is set, or by its static
      // position when neither is.
      let marginStart = marginStart ?? 0
      let marginEnd = marginEnd ?? 0
      if let startInset {
        return Solution(start: startInset, marginStart: marginStart, marginEnd: marginEnd)
      }
      if endInset == nil, let start = safeStart(outer: marginStart + edges + size + marginEnd) {
        return Solution(start: start, marginStart: marginStart, marginEnd: marginEnd)
      }
      if endInset == nil, staticAlignment == .center {
        let outer = marginStart + edges + size + marginEnd
        return Solution(
          start: staticCenter - outer / 2, marginStart: marginStart, marginEnd: marginEnd)
      }
      let end = endInset ?? (staticAlignment == .end ? staticEnd : nil)
      guard let end else {
        return Solution(start: staticStart, marginStart: marginStart, marginEnd: marginEnd)
      }
      let start = containingBlockSize - end - marginEnd - edges - size - marginStart
      return Solution(start: start, marginStart: marginStart, marginEnd: marginEnd)
    }
    let free = containingBlockSize - startInset - endInset - edges - size
    return withBothInsets(start: startInset, end: endInset, free: free)
  }

  /// "If none of the three is 'auto': If both 'margin-left' and
  /// 'margin-right' are 'auto', solve the equation under the extra
  /// constraint that the two margins get equal values, unless this would
  /// make them negative, in which case when direction of the containing
  /// block is 'ltr' ('rtl'), set 'margin-left' ('margin-right') to zero and
  /// solve for 'margin-right' ('margin-left'). If one of 'margin-left' or
  /// 'margin-right' is 'auto', solve the equation for that value. If the
  /// values are over-constrained, ignore the value for 'left' (in case the
  /// 'direction' property of the containing block is 'rtl') or 'right' (in
  /// case 'direction' is 'ltr') and solve for that value." Section 10.6.4
  /// says the same down, without the clause on negative margins, and
  /// ignores 'bottom'.
  private func withBothInsets(start: Double, end: Double, free: Double) -> Solution {
    switch (marginStart, marginEnd) {
    case (nil, nil):
      if free < 0, !centersWithNegativeMargins {
        return endGivesWay
          ? Solution(start: start, marginStart: 0, marginEnd: free)
          : Solution(start: start, marginStart: free, marginEnd: 0)
      }
      return Solution(start: start, marginStart: free / 2, marginEnd: free / 2)
    case (nil, .some(let marginEnd)):
      return Solution(start: start, marginStart: free - marginEnd, marginEnd: marginEnd)
    case (.some(let marginStart), nil):
      return Solution(start: start, marginStart: marginStart, marginEnd: free - marginStart)
    case (.some(let marginStart), .some(let marginEnd)):
      guard !endGivesWay else {
        return Solution(start: start, marginStart: marginStart, marginEnd: marginEnd)
      }
      // The start inset is ignored and solved for.
      let start = start + free - marginStart - marginEnd
      return Solution(start: start, marginStart: marginStart, marginEnd: marginEnd)
    }
  }
}
