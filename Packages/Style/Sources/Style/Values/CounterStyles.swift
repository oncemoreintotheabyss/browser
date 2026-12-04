/// The predefined counter styles of CSS Counter Styles 3, sections 6 and
/// 7, by name.
enum CounterStyles {
  /// Every predefined name, matched in ASCII lowercase.
  static let predefinedNames: Set<String> = [
    "arabic-indic", "armenian", "bengali", "cambodian", "circle", "cjk-decimal",
    "cjk-earthly-branch", "cjk-heavenly-stem", "decimal", "decimal-leading-zero", "devanagari",
    "disc", "disclosure-closed", "disclosure-open", "ethiopic-numeric", "georgian", "gujarati",
    "gurmukhi", "hebrew", "hiragana", "hiragana-iroha", "japanese-formal", "japanese-informal",
    "kannada", "katakana", "katakana-iroha", "khmer", "korean-hangul-formal",
    "korean-hanja-formal", "korean-hanja-informal", "lao", "lower-alpha", "lower-armenian",
    "lower-greek", "lower-latin", "lower-roman", "malayalam", "mongolian", "myanmar", "oriya",
    "persian", "simp-chinese-formal", "simp-chinese-informal", "square", "tamil", "telugu",
    "thai", "tibetan", "trad-chinese-formal", "trad-chinese-informal", "upper-alpha",
    "upper-armenian", "upper-latin", "upper-roman",
  ]

  /// The styles defined here; the other predefined names fall back to
  /// `decimal` (see Decisions).
  static let table: [String: CounterStyle] = {
    var table: [String: CounterStyle] = [
      "circle": symbolic("\u{25E6}"),
      "decimal": .decimal,
      "decimal-leading-zero": CounterStyle(system: .numeric(digits("0123456789")), padding: 2),
      "disc": symbolic("\u{2022}"),
      "disclosure-closed": symbolic("\u{25B8}"),
      "disclosure-open": symbolic("\u{25BE}"),
      "lower-alpha": alphabetic("abcdefghijklmnopqrstuvwxyz"),
      "lower-greek": alphabetic("αβγδεζηθικλμνξοπρστυφχψω"),
      "lower-latin": alphabetic("abcdefghijklmnopqrstuvwxyz"),
      "lower-roman": roman(lowercase: true),
      "square": symbolic("\u{25AA}"),
      "upper-alpha": alphabetic("ABCDEFGHIJKLMNOPQRSTUVWXYZ"),
      "upper-latin": alphabetic("ABCDEFGHIJKLMNOPQRSTUVWXYZ"),
      "upper-roman": roman(lowercase: false),
    ]
    for (name, digits) in numericDigits {
      table[name] = CounterStyle(system: .numeric(Self.digits(digits)))
    }
    table["cjk-decimal"]?.suffix = "\u{3001}"
    return table
  }()

  /// Section 6.1's numeric styles, by their ten digits.
  private static let numericDigits: [String: String] = [
    "arabic-indic": "٠١٢٣٤٥٦٧٨٩",
    "bengali": "০১২৩৪৫৬৭৮৯",
    "cambodian": "០១២៣៤៥៦៧៨៩",
    "cjk-decimal": "〇一二三四五六七八九",
    "devanagari": "०१२३४५६७८९",
    "gujarati": "૦૧૨૩૪૫૬૭૮૯",
    "gurmukhi": "੦੧੨੩੪੫੬੭੮੯",
    "kannada": "೦೧೨೩೪೫೬೭೮೯",
    "khmer": "០១២៣៤៥៦៧៨៩",
    "lao": "໐໑໒໓໔໕໖໗໘໙",
    "malayalam": "൦൧൨൩൪൫൬൭൮൯",
    "mongolian": "᠐᠑᠒᠓᠔᠕᠖᠗᠘᠙",
    "myanmar": "၀၁၂၃၄၅၆၇၈၉",
    "oriya": "୦୧୨୩୪୫୬୭୮୯",
    "persian": "۰۱۲۳۴۵۶۷۸۹",
    "tamil": "௦௧௨௩௪௫௬௭௮௯",
    "telugu": "౦౧౨౩౪౫౬౭౮౯",
    "thai": "๐๑๒๓๔๕๖๗๘๙",
    "tibetan": "༠༡༢༣༤༥༦༧༨༩",
  ]

  /// Each character of `text` as a symbol.
  static func digits(_ text: String) -> [String] {
    text.map(String.init)
  }

  /// Section 6.3: a bullet, followed by a space.
  private static func symbolic(_ symbol: String) -> CounterStyle {
    CounterStyle(system: .cyclic([symbol]), suffix: " ")
  }

  /// Section 6.2: from 1, no zero.
  private static func alphabetic(_ letters: String) -> CounterStyle {
    CounterStyle(system: .alphabetic(digits(letters)), range: 1...Int.max)
  }

  /// Section 6.1: additive, from 1 to 3999.
  private static func roman(lowercase: Bool) -> CounterStyle {
    let symbols: [(Int, String)] = [
      (1000, "M"), (900, "CM"), (500, "D"), (400, "CD"), (100, "C"), (90, "XC"), (50, "L"),
      (40, "XL"), (10, "X"), (9, "IX"), (5, "V"), (4, "IV"), (1, "I"),
    ]
    return CounterStyle(
      system: .additive(
        symbols.map {
          CounterStyle.AdditiveSymbol(weight: $0.0, symbol: lowercase ? $0.1.lowercased() : $0.1)
        }),
      range: 1...3999)
  }
}
