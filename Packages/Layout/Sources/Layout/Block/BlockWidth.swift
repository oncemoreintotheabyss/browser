import StyleOutput

/// The used width and horizontal margins of a block-level box in normal
/// flow.
///
/// [CSS 2, section 10.3.3](https://drafts.csswg.org/css2/#blockwidth) gives
/// the equation, and
/// [section 10.4](https://drafts.csswg.org/css2/#min-max-widths) applies
/// `min-width` and `max-width` by solving it again.
struct BlockWidth {
  /// What the equation of section 10.3.3 is solved for.
  struct Solution: Hashable, Sendable {
    /// The used width of the content box.
    var content: Double
    var marginLeft: Double
    var marginRight: Double
  }

  let style: ComputedStyle
  let edges: BoxEdges
  let containingBlock: ContainingBlock

  /// The box's min-content and max-content content widths, for the sizing
  /// keywords; asked for only when `width`, `min-width`, or `max-width` is
  /// one, since working them out lays out the box's text.
  var contents: () -> IntrinsicSizes = { .zero }

  /// Section 10.4: "The tentative used width is calculated (without
  /// 'min-width' and 'max-width') [...]. If the tentative used width is
  /// greater than 'max-width', the rules above are applied again, but this
  /// time using the computed value of 'max-width' as the computed value for
  /// 'width'. If the resulting width is smaller than 'min-width', the rules
  /// above are applied again, but this time using the value of 'min-width'
  /// as the computed value for 'width'."
  func resolved() -> Solution {
    let available = fitContentAvailable
    var solution = solved(width: preferred(style.width, available: available))
    if let maximum = maximum(available: available), solution.content > maximum {
      solution = solved(width: maximum)
    }
    // `min-width: auto` is 0 for a block in normal flow
    // (CSS Box Sizing 3, section 3.2.1).
    let minimum = minimum(available: available) ?? 0
    if solution.content < minimum {
      solution = solved(width: minimum)
    }
    return solution
  }

  /// The margins of a box whose width is already known, by the equation:
  /// for a block-level replaced element (section 10.3.4).
  func resolved(width: Double) -> Solution {
    solved(width: width)
  }

  /// The width and margins of an inline-block, whose contents have the
  /// intrinsic widths `contents`.
  ///
  /// [CSS 2, section 10.3.9](https://drafts.csswg.org/css2/#inlineblock-width):
  /// "If 'width' is 'auto', the used value is the shrink-to-fit width as for
  /// floating elements. A computed value of 'auto' for 'margin-left' or
  /// 'margin-right' becomes a used value of '0'." Section 10.3.5: the
  /// shrink-to-fit width is "min(max(preferred minimum width, available
  /// width), preferred width)", where the available width is "the width of
  /// the containing block minus the used values of 'margin-left',
  /// 'border-left-width', 'padding-left', 'padding-right',
  /// 'border-right-width', 'margin-right'". Section 10.4 then applies
  /// `min-width` and `max-width` as for a block.
  func resolvedShrinkingToFit() -> Solution {
    let marginLeft = margin(style.marginLeft) ?? 0
    let marginRight = margin(style.marginRight) ?? 0
    let available = fitContentAvailable
    let width = limited(preferred(style.width, available: available) ?? fitContent(available))
    return Solution(content: width, marginLeft: marginLeft, marginRight: marginRight)
  }

  /// A width property's value as a content-box width.
  ///
  /// Percentages refer to the width of the containing block. Under
  /// `box-sizing: border-box` the value includes padding and border, and the
  /// content box is floored at zero
  /// ([CSS Box Sizing 3, section 3.3](https://drafts.csswg.org/css-sizing-3/#box-sizing)).
  func contentWidth(_ value: LengthPercentage) -> Double {
    let width = value.resolved(against: containingBlock.width)
    switch style.boxSizing {
    case .borderBox: return max(0, width - edges.horizontal)
    case .contentBox: return max(0, width)
    }
  }

  /// A margin's value, or nil for `auto`. Percentages refer to the width of
  /// the containing block
  /// ([CSS 2, section 8.3](https://drafts.csswg.org/css2/#margin-properties)).
  func margin(_ value: LengthPercentageOrAuto) -> Double? {
    value.lengthPercentage?.resolved(against: containingBlock.width)
  }

  /// Section 10.3.3, for a width that is known (`width`) or `auto` (nil):
  ///
  ///     margin-left + border-left-width + padding-left + width +
  ///     padding-right + border-right-width + margin-right
  ///     = width of containing block
  func solved(width: Double?) -> Solution {
    var marginLeft = margin(style.marginLeft)
    var marginRight = margin(style.marginRight)
    let available = containingBlock.width - edges.horizontal

    guard let width else {
      // "If 'width' is set to 'auto', any other 'auto' values become '0' and
      // 'width' follows from the resulting equality." A width cannot be
      // negative, so when the equality would make it so it is 0 and the
      // box is over-constrained.
      let content = max(0, available - (marginLeft ?? 0) - (marginRight ?? 0))
      return overConstrained(content: content, left: marginLeft ?? 0, right: marginRight ?? 0)
    }

    // "If 'width' is not 'auto' and 'border-left-width' + 'padding-left' +
    // 'width' + 'padding-right' + 'border-right-width' (plus any of
    // 'margin-left' or 'margin-right' that are not 'auto') is larger than
    // the width of the containing block, then any 'auto' values for
    // 'margin-left' or 'margin-right' are, for the following rules, treated
    // as zero."
    if width + (marginLeft ?? 0) + (marginRight ?? 0) > available {
      marginLeft = marginLeft ?? 0
      marginRight = marginRight ?? 0
    }
    let remaining = available - width
    switch (marginLeft, marginRight) {
    case (.some(let left), .some(let right)):
      return overConstrained(content: width, left: left, right: right)
    case (.some(let left), .none):
      // "If there is exactly one value specified as 'auto', its used value
      // follows from the equality."
      return Solution(content: width, marginLeft: left, marginRight: remaining - left)
    case (.none, .some(let right)):
      return Solution(content: width, marginLeft: remaining - right, marginRight: right)
    case (.none, .none):
      // "If both 'margin-left' and 'margin-right' are 'auto', their used
      // values are equal."
      return Solution(content: width, marginLeft: remaining / 2, marginRight: remaining / 2)
    }
  }

  /// "If all of the above have a computed value other than 'auto', the
  /// values are said to be "over-constrained" and one of the used values
  /// will have to be different from its computed value. If the 'direction'
  /// property of the containing block has the value 'ltr', the specified
  /// value of 'margin-right' is ignored and the value is calculated so as to
  /// make the equality true. If the value of 'direction' is 'rtl', this
  /// happens to 'margin-left' instead." Where the containing block aligns the
  /// blocks in it, a box narrower than it goes to that side or the center
  /// instead, its margins kept
  /// ([HTML, "align descendants"](https://html.spec.whatwg.org/multipage/rendering.html#align-descendants)).
  private func overConstrained(content: Double, left: Double, right: Double) -> Solution {
    let remaining = containingBlock.width - edges.horizontal - content
    let free = remaining - left - right
    switch containingBlock.textAlign {
    case .blocksCenter where free > 0:
      return Solution(
        content: content, marginLeft: left + free / 2, marginRight: right + free / 2)
    case .blocksLeft where free > 0:
      return Solution(content: content, marginLeft: left, marginRight: remaining - left)
    case .blocksRight where free > 0:
      return Solution(content: content, marginLeft: remaining - right, marginRight: right)
    default: break
    }
    switch containingBlock.direction {
    case .leftToRight:
      return Solution(content: content, marginLeft: left, marginRight: remaining - left)
    case .rightToLeft:
      return Solution(content: content, marginLeft: remaining - right, marginRight: right)
    }
  }
}
