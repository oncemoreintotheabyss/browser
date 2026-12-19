/// Infra's ASCII case operations on strings: only A to Z and a to z change, so letters
/// outside ASCII, such as the Kelvin sign, keep their case.
///
/// https://infra.spec.whatwg.org/#ascii-lowercase
extension String {
  /// https://infra.spec.whatwg.org/#ascii-lowercase
  public func asciiLowercased() -> String {
    guard utf8.contains(where: { $0 >= 0x41 && $0 <= 0x5A }) else { return self }
    return String(String.UnicodeScalarView(unicodeScalars.map(\.asciiLowercased)))
  }

  /// https://infra.spec.whatwg.org/#ascii-uppercase
  public func asciiUppercased() -> String {
    guard utf8.contains(where: { $0 >= 0x61 && $0 <= 0x7A }) else { return self }
    return String(String.UnicodeScalarView(unicodeScalars.map(\.asciiUppercased)))
  }

  /// Whether this string and `other` are the same once both are ASCII lowercased.
  ///
  /// https://infra.spec.whatwg.org/#ascii-case-insensitive
  public func isASCIICaseInsensitiveMatch(_ other: String) -> Bool {
    unicodeScalars.count == other.unicodeScalars.count
      && zip(unicodeScalars, other.unicodeScalars).allSatisfy {
        $0.asciiLowercased == $1.asciiLowercased
      }
  }
}
