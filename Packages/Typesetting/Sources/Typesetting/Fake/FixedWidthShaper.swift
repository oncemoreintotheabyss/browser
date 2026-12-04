import DisplayList

/// Shapes text with arithmetic, the way the Ahem test font would: every
/// user-perceived character (extended grapheme cluster) is one glyph one
/// em wide, except a character made only of default-ignorable code points
/// (a zero width space, a joiner), which has no glyph at all.
///
/// A glyph's identifier is the low 16 bits of its character's first
/// scalar, so a test can tell glyphs apart and see their order. The fake
/// font has no features, so feature settings change nothing.
struct FixedWidthShaper: RunShaping {
  func shape(
    _ text: String, font: ResolvedFont, direction: TextDirection, features: [FontFeature]
  ) -> [ShapedRun] {
    guard !text.isEmpty else { return [] }

    var glyphs: [ShapedGlyph] = []
    var offset = 0
    for character in text {
      let length = character.utf16.count
      defer { offset += length }

      let scalars = character.unicodeScalars
      guard !scalars.allSatisfy(\.properties.isDefaultIgnorableCodePoint),
        let first = scalars.first
      else { continue }

      let identifier = UInt16(truncatingIfNeeded: first.value)
      glyphs.append(
        ShapedGlyph(
          identifier: identifier, position: Point(x: 0, y: 0), advance: 0, cluster: offset))
    }
    if direction == .rightToLeft {
      glyphs.reverse()
    }

    let size = font.font.size
    for index in glyphs.indices {
      glyphs[index].position = Point(x: Double(index) * size, y: 0)
      glyphs[index].advance = size
    }
    let advance = Double(glyphs.count) * size
    return [
      ShapedRun(
        font: font.font, glyphs: glyphs, range: 0..<offset, direction: direction, advance: advance)
    ]
  }

  /// Ahem's metrics: ascent 0.8 em, descent 0.2 em, no line gap, x-height
  /// and cap height 0.8 em. The underline, 0.1 em below the baseline and
  /// 0.05 em thick, is this fake's own choice.
  func metrics(of font: ResolvedFont) -> FontMetrics? {
    let size = font.font.size
    return FontMetrics(
      ascent: 0.8 * size,
      descent: 0.2 * size,
      lineGap: 0,
      xHeight: 0.8 * size,
      capHeight: 0.8 * size,
      underlinePosition: 0.1 * size,
      underlineThickness: 0.05 * size,
      unitsPerEm: 1000
    )
  }
}
