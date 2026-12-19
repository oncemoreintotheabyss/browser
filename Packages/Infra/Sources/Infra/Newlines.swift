/// Infra's newline operations on strings.
///
/// https://infra.spec.whatwg.org/#strip-newlines
extension String {
  /// Every U+000A LF and U+000D CR removed.
  ///
  /// https://infra.spec.whatwg.org/#strip-newlines
  public func strippingNewlines() -> String {
    String(String.UnicodeScalarView(unicodeScalars.filter { $0 != "\n" && $0 != "\r" }))
  }

  /// Each CR LF pair, then each remaining CR, replaced by LF.
  ///
  /// https://infra.spec.whatwg.org/#normalize-newlines
  public func normalizingNewlines() -> String {
    var output = String.UnicodeScalarView()
    var afterCR = false
    for scalar in unicodeScalars {
      if scalar == "\r" {
        output.append("\n")
      } else if !(scalar == "\n" && afterCR) {
        output.append(scalar)
      }
      afterCR = scalar == "\r"
    }
    return String(output)
  }
}
