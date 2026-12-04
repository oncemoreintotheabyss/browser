/// CSS `word-spacing`, CSS Text 3 §7.1: "Additional spacing is applied to
/// each word separator left in the text after the white space processing
/// rules have been applied, and should be applied half on each side of the
/// character". A separator with no advance (U+200B is not one anyway) gets
/// none: "if a word-separating character has a zero advance width ... the
/// user agent must not create an additional spacing between words."
///
/// It is applied to shaped runs as soon as they are shaped, so line fitting
/// and placement both see it.
enum WordSpacing {
  /// A run with every word separator widened.
  ///
  /// - Parameters:
  ///   - run: The run, its clusters as UTF-16 offsets into `text`.
  ///   - spacing: The room to add to each separator.
  ///   - text: The paragraph's text.
  static func applied(to run: ShapedRun, spacing: Double, text: ParagraphText) -> ShapedRun {
    guard spacing != 0 else { return run }

    var spaced = run
    var shift = 0.0
    for index in spaced.glyphs.indices {
      let glyph = spaced.glyphs[index]
      let widens =
        glyph.advance != 0 && text.scalar(atCodeUnit: glyph.cluster).map(isSeparator) == true
      spaced.glyphs[index].position.x += shift + (widens ? spacing / 2 : 0)
      if widens {
        spaced.glyphs[index].advance += spacing
        shift += spacing
      }
    }
    spaced.advance += shift
    return spaced
  }

  /// The word-separator characters CSS Text 3 §7.1 names.
  static func isSeparator(_ scalar: Unicode.Scalar) -> Bool {
    switch scalar.value {
    case 0x20, 0xA0, 0x1361, 0x10100, 0x10101, 0x1039F, 0x1091F: true
    default: false
    }
  }
}
