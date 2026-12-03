extension Encoding {
  /// Gets an encoding from a label, such as the value of a `charset` parameter.
  ///
  /// Leading and trailing ASCII whitespace is removed and the match is ASCII
  /// case-insensitive. Returns `nil` where the standard returns failure.
  ///
  /// https://encoding.spec.whatwg.org/#concept-encoding-get
  public init?(label: String) {
    let trimmed = Encoding.trimmingASCIIWhitespace(label.unicodeScalars)
    var normalizedLabel = String.UnicodeScalarView()
    normalizedLabel.append(contentsOf: trimmed.map(Encoding.asciiLowercased))
    guard let encoding = Encoding.labels[String(normalizedLabel)] else { return nil }
    self = encoding
  }

  /// U+0009 TAB, U+000A LF, U+000C FF, U+000D CR, or U+0020 SPACE.
  ///
  /// https://infra.spec.whatwg.org/#ascii-whitespace
  private static func isASCIIWhitespace(_ scalar: Unicode.Scalar) -> Bool {
    switch scalar {
    case "\u{09}", "\u{0A}", "\u{0C}", "\u{0D}", "\u{20}": true
    default: false
    }
  }

  private static func trimmingASCIIWhitespace(
    _ scalars: String.UnicodeScalarView
  ) -> Substring.UnicodeScalarView {
    var trimmed = scalars[...]
    while let first = trimmed.first, isASCIIWhitespace(first) {
      trimmed.removeFirst()
    }
    while let last = trimmed.last, isASCIIWhitespace(last) {
      trimmed.removeLast()
    }
    return trimmed
  }

  /// https://infra.spec.whatwg.org/#ascii-lowercase
  private static func asciiLowercased(_ scalar: Unicode.Scalar) -> Unicode.Scalar {
    guard ("A"..."Z").contains(scalar) else { return scalar }
    return Unicode.Scalar(UInt8(scalar.value) + 0x20)
  }
}
