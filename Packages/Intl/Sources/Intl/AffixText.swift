/// Text a pattern puts beside a number, such as a unit or a compact
/// notation's abbreviation, as pieces: the whitespace at either end is a
/// literal, and the rest is the piece of the given type, as ICU splits it.
enum AffixText {
  /// The pieces of the text, none for empty text.
  static func parts(_ text: Substring, type: NumberFormatPartType) -> [NumberFormatPart] {
    let leading = text.prefix { $0.isWhitespace }
    let rest = text.dropFirst(leading.count)
    let trailingCount = rest.reversed().prefix { $0.isWhitespace }.count
    let core = rest.dropLast(trailingCount)
    let trailing = rest.suffix(trailingCount)
    return [
      NumberFormatPart(type: .literal, value: String(leading)),
      NumberFormatPart(type: type, value: String(core)),
      NumberFormatPart(type: .literal, value: String(trailing)),
    ].filter { !$0.value.isEmpty }
  }

  /// The pieces of a pattern with one `{0}` for the number, the text
  /// around it of the given type.
  static func parts(
    ofPattern pattern: String, type: NumberFormatPartType, number: [NumberFormatPart]
  ) -> [NumberFormatPart] {
    guard let placeholder = pattern.firstRange(of: "{0}") else {
      return number + parts(Substring(pattern), type: type)
    }
    return parts(pattern[..<placeholder.lowerBound], type: type) + number
      + parts(pattern[placeholder.upperBound...], type: type)
  }
}
