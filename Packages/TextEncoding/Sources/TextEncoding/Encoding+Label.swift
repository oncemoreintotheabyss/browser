import Infra

extension Encoding {
  /// Gets an encoding from a label, such as the value of a `charset` parameter.
  ///
  /// Leading and trailing ASCII whitespace is removed and the match is ASCII
  /// case-insensitive. Returns `nil` where the standard returns failure.
  ///
  /// https://encoding.spec.whatwg.org/#concept-encoding-get
  public init?(label: String) {
    let normalizedLabel = label.strippingLeadingAndTrailingASCIIWhitespace().asciiLowercased()
    guard let encoding = Encoding.labels[normalizedLabel] else { return nil }
    self = encoding
  }
}
