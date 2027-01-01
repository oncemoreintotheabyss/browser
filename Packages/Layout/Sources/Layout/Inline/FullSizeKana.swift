/// `text-transform: full-size-kana`.
///
/// [CSS Text 4, section 2.1](https://drafts.csswg.org/css-text-4/#valdef-text-transform-full-size-kana):
/// "Converts all small Kana characters to the equivalent full-size Kana", by the mappings of
/// its appendix "Small Kana Mappings".
enum FullSizeKana {
  private static let small = """
    ぁぃぅぇぉゕゖっゃゅょゎ\u{1B132}\u{1B150}\u{1B151}\u{1B152}\
    ァィゥェォヵㇰヶㇱㇲッㇳㇴㇵㇶㇷㇸㇹㇺャュョㇻㇼㇽㇾㇿヮ\
    \u{1B155}\u{1B164}\u{1B165}\u{1B166}\u{1B167}\
    ｧｨｩｪｫｬｭｮｯ
    """

  private static let fullSize = """
    あいうえおかけつやゆよわこゐゑを\
    アイウエオカクケシスツトヌハヒフヘホムヤユヨラリルレロワ\
    コヰヱヲン\
    ｱｲｳｴｵﾔﾕﾖﾂ
    """

  private static let mappings = Dictionary(
    uniqueKeysWithValues: zip(small.unicodeScalars, fullSize.unicodeScalars))

  static func of(_ scalar: Unicode.Scalar) -> Unicode.Scalar {
    mappings[scalar] ?? scalar
  }
}
