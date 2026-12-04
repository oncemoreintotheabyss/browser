import StyleOutput

/// What a length needs to become CSS pixels: CSS Values 4, section 6.
///
/// Which font size `em` means depends on the property: the element's own
/// for most, the parent's for `font-size` itself (section 6.1.1, the
/// "font-affecting properties"). The computing code builds the right
/// context for each.
struct LengthContext {
  /// What `em` is, in CSS pixels.
  var fontSize: Double
  /// What `rem` is: the root element's font size.
  var rootFontSize: Double
  /// What `lh` is: the computed `line-height` as a length.
  var lineHeight: Double
  /// What `rlh` is: the root element's.
  var rootLineHeight: Double
  var viewportWidth: Double
  var viewportHeight: Double
  /// Whether the inline axis is horizontal, for `vi` and `vb`.
  var isHorizontal = true
  var metrics = FontMetrics.fallback

  /// CSS pixels in one `unit`.
  func pixels(per unit: LengthUnit) -> Double {
    if let absolute = unit.pixelsPerUnit { return absolute }
    let viewportInline = isHorizontal ? viewportWidth : viewportHeight
    let viewportBlock = isHorizontal ? viewportHeight : viewportWidth
    switch unit {
    case .capHeight: return fontSize * metrics.capHeight
    case .characterAdvance: return fontSize * metrics.zeroAdvance
    case .fontSize: return fontSize
    case .ideographAdvance: return fontSize * metrics.ideographAdvance
    case .lineHeight: return lineHeight
    case .rootCapHeight: return rootFontSize * metrics.capHeight
    case .rootCharacterAdvance: return rootFontSize * metrics.zeroAdvance
    case .rootFontSize: return rootFontSize
    case .rootIdeographAdvance: return rootFontSize * metrics.ideographAdvance
    case .rootLineHeight: return rootLineHeight
    case .rootXHeight: return rootFontSize * metrics.xHeight
    case .xHeight: return fontSize * metrics.xHeight
    case .viewportWidth, .dynamicViewportWidth, .largeViewportWidth, .smallViewportWidth:
      return viewportWidth / 100
    case .viewportHeight, .dynamicViewportHeight, .largeViewportHeight, .smallViewportHeight:
      return viewportHeight / 100
    case .viewportInline, .dynamicViewportInline, .largeViewportInline, .smallViewportInline:
      return viewportInline / 100
    case .viewportBlock, .dynamicViewportBlock, .largeViewportBlock, .smallViewportBlock:
      return viewportBlock / 100
    case .viewportMinimum, .dynamicViewportMinimum, .largeViewportMinimum,
      .smallViewportMinimum:
      return min(viewportWidth, viewportHeight) / 100
    case .viewportMaximum, .dynamicViewportMaximum, .largeViewportMaximum,
      .smallViewportMaximum:
      return max(viewportWidth, viewportHeight) / 100
    default: return 1
    }
  }

  /// The sum of the value's lengths, in CSS pixels, ignoring any
  /// percentage.
  func pixels(_ length: SpecifiedLength) -> Double {
    length.terms.reduce(0) { $0 + $1.value * pixels(per: $1.unit) }
  }

  /// The computed `<length-percentage>`: lengths absolute, a percentage
  /// kept (CSS Values 4, section 5.6.1).
  func lengthPercentage(_ length: SpecifiedLength) -> LengthPercentage {
    guard let percent = length.percentage else { return .length(pixels: pixels(length)) }
    if length.terms.isEmpty { return .percentage(percent: percent) }
    return .calculation(pixels: pixels(length), percent: percent)
  }
}
