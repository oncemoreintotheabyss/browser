/// Infra's ASCII whitespace operations on strings.
///
/// https://infra.spec.whatwg.org/#strip-leading-and-trailing-ascii-whitespace
extension String {
  /// https://infra.spec.whatwg.org/#strip-leading-and-trailing-ascii-whitespace
  public func strippingLeadingAndTrailingASCIIWhitespace() -> String {
    let scalars = unicodeScalars
    guard let first = scalars.firstIndex(where: { !$0.isASCIIWhitespace }),
      let last = scalars.lastIndex(where: { !$0.isASCIIWhitespace })
    else { return "" }
    return String(scalars[first...last])
  }

  /// Leading and trailing ASCII whitespace removed, and each run of it inside replaced by
  /// one U+0020 SPACE.
  ///
  /// https://infra.spec.whatwg.org/#strip-and-collapse-ascii-whitespace
  public func strippingAndCollapsingASCIIWhitespace() -> String {
    splitOnASCIIWhitespace().joined(separator: " ")
  }

  /// The tokens between runs of ASCII whitespace, with none empty.
  ///
  /// https://infra.spec.whatwg.org/#split-on-ascii-whitespace
  public func splitOnASCIIWhitespace() -> [String] {
    unicodeScalars.split(whereSeparator: \.isASCIIWhitespace).map(String.init)
  }

  /// The tokens between commas, each stripped of leading and trailing ASCII whitespace. A
  /// token may be empty, the empty string has none, and a trailing comma gives no token after
  /// it.
  ///
  /// https://infra.spec.whatwg.org/#split-on-commas
  public func splitOnCommas() -> [String] {
    guard !isEmpty else { return [] }
    var tokens = unicodeScalars.split(separator: ",", omittingEmptySubsequences: false)
      .map { String($0).strippingLeadingAndTrailingASCIIWhitespace() }
    if unicodeScalars.last == "," { tokens.removeLast() }
    return tokens
  }
}
