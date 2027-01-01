/// `text-transform: full-width`.
///
/// [CSS Text 4, section 2.1](https://drafts.csswg.org/css-text-4/#valdef-text-transform-full-width):
/// "Puts all typographic character units in full-width form. If a character does not have a
/// corresponding full-width form, it is left as is." The forms are those of `UnicodeData.txt`:
/// a character that is another's `<wide>` decomposition becomes that other, and one with a
/// `<narrow>` decomposition becomes what it decomposes to.
enum FullWidthForm {
  /// The ranges that map in order.
  private static let ranges: [(narrow: ClosedRange<UInt32>, wide: UInt32)] = [
    (0x21...0x7E, 0xFF01),
    (0x2985...0x2986, 0xFF5F),
    (0xFFA1...0xFFBE, 0x3131),
    (0xFFC2...0xFFC7, 0x314F),
    (0xFFCA...0xFFCF, 0x3155),
    (0xFFD2...0xFFD7, 0x315B),
    (0xFFDA...0xFFDC, 0x3161),
    (0xFFE9...0xFFEC, 0x2190),
  ]

  private static let others: [Unicode.Scalar: Unicode.Scalar] = [
    " ": "\u{3000}",
    "¢": "\u{FFE0}",
    "£": "\u{FFE1}",
    "¥": "\u{FFE5}",
    "¦": "\u{FFE4}",
    "¬": "\u{FFE2}",
    "¯": "\u{FFE3}",
    "₩": "\u{FFE6}",
    "\u{FFA0}": "\u{3164}",
    "\u{FFE8}": "\u{2502}",
    "\u{FFED}": "\u{25A0}",
    "\u{FFEE}": "\u{25CB}",
  ]

  /// What U+FF61 to U+FF9F, half-width katakana and its punctuation, decompose to. The last two,
  /// the sound marks, become combining ones.
  private static let katakana = Array(
    """
    。「」、・ヲァィゥェォャュョッーアイウエオカキクケコサシスセソタチツテト\
    ナニヌネノハヒフヘホマミムメモヤユヨラリルレロワン\u{3099}\u{309A}
    """.unicodeScalars)

  static func of(_ scalar: Unicode.Scalar) -> Unicode.Scalar {
    let value = scalar.value
    if (0xFF61...0xFF9F).contains(value) { return katakana[Int(value - 0xFF61)] }
    for range in ranges where range.narrow.contains(value) {
      return Unicode.Scalar(range.wide + value - range.narrow.lowerBound) ?? scalar
    }
    return others[scalar] ?? scalar
  }
}
