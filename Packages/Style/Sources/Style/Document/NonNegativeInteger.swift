/// [The rules for parsing non-negative integers](https://html.spec.whatwg.org/multipage/common-microsyntaxes.html#rules-for-parsing-non-negative-integers):
/// the rules for parsing integers, then an error for a value below zero.
enum NonNegativeInteger {
  /// Leading ASCII white space skipped, then an optional `+` or `-`, then
  /// digits; anything after them is ignored. Nil for an error: no digit,
  /// or a negative value.
  static func parse(_ text: String) -> Int? {
    var scalars = Substring(text).unicodeScalars.drop {
      [" ", "\t", "\n", "\u{0C}", "\r"].contains($0)
    }
    var isNegative = false
    if scalars.first == "-" || scalars.first == "+" {
      isNegative = scalars.first == "-"
      scalars = scalars.dropFirst()
    }
    let digits = String(String.UnicodeScalarView(scalars.prefix { ("0"..."9").contains($0) }))
    guard let value = Int(digits) else { return nil }
    if isNegative { return value == 0 ? 0 : nil }
    return value
  }
}
