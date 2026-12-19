/// The byte and code point classes Fetch's HTTP algorithms name, over code points that stand
/// for bytes.
///
/// https://fetch.spec.whatwg.org/#http
enum HTTPByte {
  /// U+0009 TAB or U+0020 SPACE.
  ///
  /// https://fetch.spec.whatwg.org/#http-tab-or-space
  static func isTabOrSpace(_ scalar: Unicode.Scalar) -> Bool {
    scalar == "\t" || scalar == " "
  }

  /// LF, CR, TAB, or SPACE.
  ///
  /// https://fetch.spec.whatwg.org/#http-whitespace
  static func isWhitespace(_ scalar: Unicode.Scalar) -> Bool {
    scalar == "\n" || scalar == "\r" || isTabOrSpace(scalar)
  }

  /// A `tchar` of the `token` production.
  static func isTokenCodePoint(_ scalar: Unicode.Scalar) -> Bool {
    switch scalar {
    case "!", "#", "$", "%", "&", "'", "*", "+", "-", ".", "^", "_", "`", "|", "~": true
    case "0"..."9", "A"..."Z", "a"..."z": true
    default: false
    }
  }

  /// `text` with A to Z lowercased: "byte-lowercase".
  static func lowercased(_ text: String) -> String {
    string(
      text.unicodeScalars.map { scalar in
        ("A"..."Z").contains(scalar) ? Unicode.Scalar(UInt8(scalar.value) + 0x20) : scalar
      })
  }

  /// `text` with a to z uppercased: "byte-uppercase".
  static func uppercased(_ text: String) -> String {
    string(
      text.unicodeScalars.map { scalar in
        ("a"..."z").contains(scalar) ? Unicode.Scalar(UInt8(scalar.value) - 0x20) : scalar
      })
  }

  /// "Byte-case-insensitive match".
  static func caseInsensitiveEquals(_ first: String, _ second: String) -> Bool {
    lowercased(first) == lowercased(second)
  }

  static func string(_ scalars: some Sequence<Unicode.Scalar>) -> String {
    var text = String.UnicodeScalarView()
    text.append(contentsOf: scalars)
    return String(text)
  }
}
