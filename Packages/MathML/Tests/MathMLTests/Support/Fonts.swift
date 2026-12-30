import CoreText

@testable import MathML

/// Fonts that come with the system, at a size that makes a design unit one pixel.
enum Fonts {
  /// STIX Two Math, which has a `MATH` table, 1000 units to the em.
  static var math: CTFont { CTFontCreateWithName("STIXTwoMath-Regular" as CFString, 1000, nil) }

  /// Times New Roman, which has none, 2048 units to the em.
  static var text: CTFont { CTFontCreateWithName("TimesNewRomanPSMT" as CFString, 2048, nil) }
}

extension MathBox {
  /// A box about the size of a digit in those fonts, none of it below its baseline.
  static let digit = MathBox(inlineSize: 500, lineAscent: 700, lineDescent: 0)
}
