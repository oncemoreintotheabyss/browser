/// What kind of subtag a lowercase string of ASCII letters and digits is,
/// by UTS 35's `unicode_locale_id` grammar.
enum Subtag {
  /// `unicode_language_subtag`: two or three, or five to eight, letters.
  static func isLanguage(_ subtag: String) -> Bool {
    [2, 3, 5, 6, 7, 8].contains(subtag.utf8.count) && subtag.utf8.allSatisfy(isLetter)
  }

  /// `unicode_script_subtag`: four letters.
  static func isScript(_ subtag: String) -> Bool {
    subtag.utf8.count == 4 && subtag.utf8.allSatisfy(isLetter)
  }

  /// `unicode_region_subtag`: two letters or three digits.
  static func isRegion(_ subtag: String) -> Bool {
    switch subtag.utf8.count {
    case 2: subtag.utf8.allSatisfy(isLetter)
    case 3: subtag.utf8.allSatisfy(isDigit)
    default: false
    }
  }

  /// `unicode_variant_subtag`: five to eight letters and digits, or a digit
  /// and three letters or digits.
  static func isVariant(_ subtag: String) -> Bool {
    switch subtag.utf8.count {
    case 4: subtag.utf8.first.map(isDigit) ?? false
    case 5...8: true
    default: false
    }
  }

  /// A singleton other than `x`, which starts an extension.
  static func isSingleton(_ subtag: String) -> Bool {
    subtag.utf8.count == 1 && subtag != "x"
  }

  /// `attribute` and `type`: three to eight letters and digits.
  static func isThreeToEight(_ subtag: String) -> Bool {
    (3...8).contains(subtag.utf8.count)
  }

  /// `key`: a letter or digit, then a letter.
  static func isUnicodeKey(_ subtag: String) -> Bool {
    subtag.utf8.count == 2 && isLetter(subtag.utf8.last ?? 0)
  }

  /// `tkey`: a letter, then a digit.
  static func isTransformedKey(_ subtag: String) -> Bool {
    subtag.utf8.count == 2 && isLetter(subtag.utf8.first ?? 0) && isDigit(subtag.utf8.last ?? 0)
  }

  /// An `other_extensions` subtag: two to eight letters and digits.
  static func isOtherExtension(_ subtag: String) -> Bool {
    (2...8).contains(subtag.utf8.count)
  }

  /// A `pu_extensions` subtag: one to eight letters and digits.
  static func isPrivateUse(_ subtag: String) -> Bool {
    (1...8).contains(subtag.utf8.count)
  }

  static func isLetter(_ byte: UInt8) -> Bool {
    (UInt8(ascii: "a")...UInt8(ascii: "z")).contains(byte)
  }

  static func isDigit(_ byte: UInt8) -> Bool {
    (UInt8(ascii: "0")...UInt8(ascii: "9")).contains(byte)
  }
}
