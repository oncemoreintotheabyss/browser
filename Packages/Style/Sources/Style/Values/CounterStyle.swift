/// Counter styles: CSS Counter Styles 3.
enum CounterStyle {
  /// The names of the predefined counter styles (sections 6 and 7), which
  /// are matched in ASCII lowercase.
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

  static func isPredefined(_ name: String) -> Bool {
    predefinedNames.contains(name)
  }
}
