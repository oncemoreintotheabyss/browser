import StyleOutput

/// The font extents and line height of an inline box or a run of text, and
/// the box used to align it in a line.
///
/// [CSS 2, section 10.8.1](https://drafts.csswg.org/css2/#leading): "determine
/// the leading L to add, where L = line-height - AD. Half the leading is
/// added above A and the other half below D, giving the glyph and its
/// leading a total height above the baseline of A' = A + L/2 and a total
/// depth of D' = D + L/2."
struct InlineMetrics: Sendable {
  var extents: FontExtents

  /// The used `line-height`.
  ///
  /// [Section 10.8.1](https://drafts.csswg.org/css2/#propdef-line-height):
  /// "normal: Tells user agents to set the used value to a "reasonable"
  /// value based on the font of the element." That is the font's ascent,
  /// descent, and line gap. "<number>: The used value of the property is
  /// this number multiplied by the element's font size." A percentage is a
  /// length already in the computed style.
  var lineHeight: Double

  var fontSize: Double

  init(style: ComputedStyle, measurer: StyledTextMeasurer) {
    extents = measurer.extents(of: style)
    fontSize = style.fontSize
    lineHeight = style.lineHeight.resolved(fontSize: style.fontSize) ?? extents.normalLineHeight
  }

  /// A': the height of the alignment box above the baseline.
  var ascentWithLeading: Double {
    extents.ascent + (lineHeight - extents.ascent - extents.descent) / 2
  }

  /// D': the depth of the alignment box below the baseline.
  var descentWithLeading: Double { lineHeight - ascentWithLeading }
}
