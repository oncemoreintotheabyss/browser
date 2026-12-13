extension Unicode.Scalar {
  /// Whether this code point may appear in a pattern's group name: in
  /// ECMAScript's IdentifierStart set when `first`, in its IdentifierPart set
  /// otherwise.
  /// https://urlpattern.spec.whatwg.org/#is-a-valid-name-code-point
  func isValidNameCodePoint(first: Bool) -> Bool {
    if first {
      return properties.isIDStart || self == "$" || self == "_"
    }
    return properties.isIDContinue || self == "$" || self == "\u{200C}" || self == "\u{200D}"
  }
}
