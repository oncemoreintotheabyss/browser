/// The Infra standard's ASCII string operations on Unicode scalars and strings, for header
/// values and directives. The byte-level ones the structured field parser uses are beside it.
///
/// https://infra.spec.whatwg.org/#strings
extension ASCII {
  /// Tab, line feed, form feed, carriage return, and space.
  static func isWhitespace(_ scalar: Unicode.Scalar) -> Bool {
    scalar == "\t" || scalar == "\n" || scalar == "\u{0C}" || scalar == "\r" || scalar == " "
  }

  /// A C0 control or delete that is not whitespace.
  static func isNonWhitespaceControl(_ scalar: Unicode.Scalar) -> Bool {
    (scalar.value < 0x20 || scalar.value == 0x7F) && !isWhitespace(scalar)
  }

  static func isAlpha(_ scalar: Unicode.Scalar) -> Bool {
    ("a"..."z").contains(scalar) || ("A"..."Z").contains(scalar)
  }

  static func isDigit(_ scalar: Unicode.Scalar) -> Bool {
    ("0"..."9").contains(scalar)
  }

  static func isHexDigit(_ scalar: Unicode.Scalar) -> Bool {
    isDigit(scalar) || ("a"..."f").contains(scalar) || ("A"..."F").contains(scalar)
  }

  /// Strips leading and trailing ASCII whitespace.
  static func strippingWhitespace(_ text: some StringProtocol) -> String {
    let scalars = Array(text.unicodeScalars)
    guard let first = scalars.firstIndex(where: { !isWhitespace($0) }),
      let last = scalars.lastIndex(where: { !isWhitespace($0) })
    else { return "" }

    var result = String.UnicodeScalarView()
    result.append(contentsOf: scalars[first...last])
    return String(result)
  }

  /// Splits on runs of ASCII whitespace, leaving out empty pieces.
  static func splitOnWhitespace(_ text: some StringProtocol) -> [String] {
    text.unicodeScalars.split(whereSeparator: isWhitespace).map {
      String(String.UnicodeScalarView($0))
    }
  }

  /// ASCII lowercase: `A` to `Z` become `a` to `z`, and every other scalar stays.
  static func lowercased(_ text: some StringProtocol) -> String {
    var result = String.UnicodeScalarView()
    for scalar in text.unicodeScalars {
      let isUpper = ("A"..."Z").contains(scalar)
      result.append(isUpper ? Unicode.Scalar(scalar.value + 0x20)! : scalar)
    }
    return String(result)
  }

  /// Whether two strings are equal after ASCII lowercasing.
  static func caseInsensitiveEquals(_ first: some StringProtocol, _ second: some StringProtocol)
    -> Bool
  {
    first.lowercased() == second.lowercased()
  }
}
