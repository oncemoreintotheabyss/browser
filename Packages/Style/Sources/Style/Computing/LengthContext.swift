import StyleOutput

/// What a length needs to become CSS pixels: CSS Values 4, section 6.
///
/// Which font size `em` means depends on the property: the element's own
/// for most, the parent's for `font-size` itself (section 6.1.1, the
/// "font-affecting properties"). The computing code builds the right
/// context for each.
struct LengthContext: Sendable {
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
  /// The element's font's metrics, for `ex`, `ch`, `cap`, and `ic`.
  var metrics = FontMetrics.fallback
  /// The root element's, for `rex`, `rch`, `rcap`, and `ric`.
  var rootMetrics = FontMetrics.fallback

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
    case .rootCapHeight: return rootFontSize * rootMetrics.capHeight
    case .rootCharacterAdvance: return rootFontSize * rootMetrics.zeroAdvance
    case .rootFontSize: return rootFontSize
    case .rootIdeographAdvance: return rootFontSize * rootMetrics.ideographAdvance
    case .rootLineHeight: return rootLineHeight
    case .rootXHeight: return rootFontSize * rootMetrics.xHeight
    case .xHeight: return fontSize * metrics.xHeight
    case .viewportWidth, .dynamicViewportWidth, .largeViewportWidth, .smallViewportWidth,
      .containerWidth:
      return viewportWidth / 100
    case .viewportHeight, .dynamicViewportHeight, .largeViewportHeight, .smallViewportHeight,
      .containerHeight:
      return viewportHeight / 100
    case .viewportInline, .dynamicViewportInline, .largeViewportInline, .smallViewportInline,
      .containerInline:
      return viewportInline / 100
    case .viewportBlock, .dynamicViewportBlock, .largeViewportBlock, .smallViewportBlock,
      .containerBlock:
      return viewportBlock / 100
    case .viewportMinimum, .dynamicViewportMinimum, .largeViewportMinimum,
      .smallViewportMinimum, .containerMinimum:
      return min(viewportWidth, viewportHeight) / 100
    case .viewportMaximum, .dynamicViewportMaximum, .largeViewportMaximum,
      .smallViewportMaximum, .containerMaximum:
      return max(viewportWidth, viewportHeight) / 100
    default: return 1
    }
  }

  /// Lengths for checking that a declaration whose math functions need the
  /// element would parse once it is known: any sizes do.
  static let placeholder = Self(
    fontSize: 16, rootFontSize: 16, lineHeight: 19.2, rootLineHeight: 19.2, viewportWidth: 800,
    viewportHeight: 600)

  /// The largest length, in CSS pixels, an infinite calculation is clamped
  /// to (CSS Values 4, section 10.12, leaves the limit to the UA): the
  /// largest layout unit of Chromium, so that layout never sees infinity.
  static let largestLength = 33_554_428.0

  /// The sum of the value's lengths, in CSS pixels, ignoring any
  /// percentage, censored as a top-level calculation (CSS Values 4,
  /// section 10.9.2).
  func pixels(_ length: SpecifiedLength) -> Double {
    let terms = length.terms.reduce(0) { $0 + $1.value * pixels(per: $1.unit) }
    guard !length.calculations.isEmpty || !terms.isFinite else { return terms }
    let evaluator = CalculationEvaluator(pixelsPerUnit: { pixels(per: $0) })
    let total = length.calculations.reduce(terms) { $0 + (evaluator.evaluate($1) ?? 0) }
    return CalculationEvaluator.censored(total, limit: Self.largestLength)
  }

  /// The computed `<length-percentage>`: lengths absolute, a percentage
  /// kept (CSS Values 4, section 5.6.1).
  func lengthPercentage(_ length: SpecifiedLength) -> LengthPercentage {
    if length.calculations.contains(where: \.containsPercentage) { return expression(of: length) }
    guard let written = length.percentage else { return .length(pixels: pixels(length)) }
    let percent =
      written.isFinite ? written : CalculationEvaluator.censored(written, limit: Self.largestLength)
    if length.terms.isEmpty, length.calculations.isEmpty { return .percentage(percent: percent) }
    return .calculation(pixels: pixels(length), percent: percent)
  }
}
