/// Infra's code unit prefix and suffix: whether one string begins or ends with another, code
/// unit by code unit. Swift's `hasPrefix(_:)` and `hasSuffix(_:)` are not that: they compare
/// characters by canonical equivalence, so `"A\u{308}"` does not have the prefix `"A"` but
/// does have the prefix `"\u{C4}"`.
///
/// They work on UTF-8 bytes, which gives the same result as working on UTF-16 code units: a
/// `String` holds only whole code points, and in both encodings one string's code units
/// begin or end another's exactly when its code points do. They are inlinable because
/// parsers call them while scanning input.
///
/// https://infra.spec.whatwg.org/#code-unit-prefix
extension String {
  /// Whether this string is a code unit prefix of `input`: "`input` starts with this string".
  ///
  /// https://infra.spec.whatwg.org/#code-unit-prefix
  @inlinable
  public func isCodeUnitPrefix(of input: String) -> Bool {
    input.utf8.starts(with: utf8)
  }

  /// Whether this string is a code unit suffix of `input`: "`input` ends with this string".
  ///
  /// https://infra.spec.whatwg.org/#code-unit-suffix
  @inlinable
  public func isCodeUnitSuffix(of input: String) -> Bool {
    input.utf8.reversed().starts(with: utf8.reversed())
  }
}
