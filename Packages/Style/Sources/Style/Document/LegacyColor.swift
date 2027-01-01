import Infra
import StyleOutput

/// The HTML Standard's
/// [rules for parsing a legacy color value](https://html.spec.whatwg.org/multipage/common-microsyntaxes.html#rules-for-parsing-a-legacy-colour-value),
/// which make a color of almost any text: `bgcolor=chucknorris` is a dark
/// red.
enum LegacyColor {
  /// The color, or nil where the rules return failure: for the empty string
  /// and for `transparent`.
  static func parse(_ text: String) -> AbsoluteColor? {
    guard !text.isEmpty else { return nil }
    let input = text.strippingLeadingAndTrailingASCIIWhitespace().asciiLowercased()
    if input == "transparent" { return nil }
    if let named = NamedColors.table[input] { return AbsoluteColor(rgb: named) }
    let scalars = Array(input.unicodeScalars)
    if scalars.count == 4, scalars[0] == "#", scalars.dropFirst().allSatisfy(\.isASCIIHexDigit) {
      return AbsoluteColor(rgb: scalars.dropFirst().reduce(0) { $0 << 8 | digit($1) * 17 })
    }
    return AbsoluteColor(rgb: components(of: scalars).reduce(0) { $0 << 8 | $1 })
  }

  /// Red, green, and blue from the first 128 characters cut in three, every
  /// character that is not a hexadecimal digit counting as 0.
  private static func components(of scalars: [Unicode.Scalar]) -> [UInt32] {
    var characters = scalars.flatMap { $0.value > 0xFFFF ? ["0", "0"] : [$0] }
    characters = Array(characters.prefix(128))
    if characters.first == "#" { characters.removeFirst() }
    var digits = characters.map { $0.isASCIIHexDigit ? digit($0) : 0 }
    while digits.isEmpty || !digits.count.isMultiple(of: 3) { digits.append(0) }

    var length = digits.count / 3
    var parts = (0..<3).map { digits[($0 * length)..<(($0 + 1) * length)] }
    if length > 8 {
      parts = parts.map { $0.suffix(8) }
      length = 8
    }
    while length > 2, parts.allSatisfy({ $0.first == 0 }) {
      parts = parts.map { $0.dropFirst() }
      length -= 1
    }
    return parts.map { $0.prefix(2).reduce(0) { $0 << 4 | $1 } }
  }

  private static func digit(_ scalar: Unicode.Scalar) -> UInt32 {
    scalar.properties.numericType == .decimal ? scalar.value - 48 : scalar.value - 87
  }
}
