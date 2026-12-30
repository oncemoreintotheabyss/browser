import StyleOutput

/// `width`, `min-width`, and `max-width` as content widths, with the sizing
/// keywords: [CSS Box Sizing 3, sections 3.1 and
/// 5](https://drafts.csswg.org/css-sizing-3/#sizing-values). `min-content`
/// and `max-content` are the box's intrinsic widths; `fit-content` is
/// "min(max-content size, max(min-content size, stretch-fit size))", the
/// stretch-fit size being the available width less margins, borders, and
/// padding; `stretch` is that size, floored at 0. The keywords give
/// content-box widths whatever `box-sizing` is.
extension BlockWidth {
  /// The width `fit-content` and shrink-to-fit fill: the containing
  /// block's, less the margins (`auto` as 0), borders, and padding.
  var fitContentAvailable: Double {
    (containingBlock.stretchWidth ?? containingBlock.width)
      - (margin(style.marginLeft) ?? 0) - (margin(style.marginRight) ?? 0) - edges.horizontal
  }

  /// `width` (or another preferred size) as a content width, or nil for
  /// `auto`.
  func preferred(_ size: PreferredSize, available: Double) -> Double? {
    switch size {
    case .auto: nil
    case .fitContent: fitContent(available)
    case .lengthPercentage(let value): contentWidth(value)
    case .maxContent: contents().maximum
    case .minContent: contents().minimum
    case .stretch: max(0, available)
    }
  }

  /// `max-width` as a content width, or nil for `none`.
  func maximum(available: Double) -> Double? {
    switch style.maxWidth {
    case .fitContent: fitContent(available)
    case .lengthPercentage(let value): contentWidth(value)
    case .maxContent: contents().maximum
    case .minContent: contents().minimum
    case .none: nil
    case .stretch: max(0, available)
    }
  }

  /// `min-width` as a content width, or nil for `auto`.
  func minimum(available: Double) -> Double? {
    preferred(style.minWidth, available: available)
  }

  /// "min(max-content size, max(min-content size, stretch-fit size))",
  /// which is CSS 2's shrink-to-fit width.
  func fitContent(_ available: Double) -> Double {
    let sizes = contents()
    return min(max(sizes.minimum, available), sizes.maximum)
  }

  /// `width` within `max-width`, then `min-width` (CSS 2, section 10.4).
  func limited(_ width: Double) -> Double {
    let available = fitContentAvailable
    var result = width
    if let maximum = maximum(available: available), result > maximum { result = maximum }
    if let minimum = minimum(available: available), result < minimum { result = minimum }
    return result
  }
}
