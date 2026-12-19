/// Code points the HTML tokenizer names that Infra does not: its other classes are Infra's.
extension Unicode.Scalar {
  static let replacementCharacter: Unicode.Scalar = "\u{FFFD}"

  /// Tab, line feed, form feed, or space. Carriage return never reaches the tokenizer.
  var isHTMLWhitespace: Bool { self == " " || self == "\n" || self == "\t" || self == "\u{C}" }
}
