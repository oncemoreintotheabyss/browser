import CoreText
import DisplayList

extension FontResolver {
  /// The metrics of a font at its size, read from the font with CoreText.
  /// Nil when the face cannot be found.
  public func metrics(of font: Font) -> FontMetrics? {
    guard let coreTextFont = CoreTextFontFactory().makeFont(font) else { return nil }

    return FontMetrics(coreTextFont: coreTextFont)
  }
}

extension FontMetrics {
  /// Reads a CoreText font's metrics, which are already scaled to its size.
  init(coreTextFont font: CTFont) {
    let size = Double(CTFontGetSize(font))
    let ascent = Double(CTFontGetAscent(font))
    let xHeight = Double(CTFontGetXHeight(font))
    let capHeight = Double(CTFontGetCapHeight(font))
    self.init(
      ascent: ascent,
      descent: Double(CTFontGetDescent(font)),
      lineGap: Double(CTFontGetLeading(font)),
      xHeight: xHeight > 0 ? xHeight : size / 2,
      capHeight: capHeight > 0 ? capHeight : ascent,
      // CoreText's `y` grows upward, so a position under the baseline is
      // negative there.
      underlinePosition: -Double(CTFontGetUnderlinePosition(font)),
      underlineThickness: Double(CTFontGetUnderlineThickness(font)),
      unitsPerEm: Int(CTFontGetUnitsPerEm(font))
    )
  }
}
