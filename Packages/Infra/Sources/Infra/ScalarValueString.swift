/// Infra's scalar value strings, on UTF-16 code units: the form in which a JavaScript string
/// or a DOM string can hold a lone surrogate.
///
/// A `String` cannot hold a surrogate, so every `String` is already a scalar value string and
/// these are not on `String`.
///
/// https://infra.spec.whatwg.org/#scalar-value-string
extension Collection<UInt16> {
  /// Whether every code point is a scalar value: no surrogate stands outside a pair.
  ///
  /// https://infra.spec.whatwg.org/#scalar-value-string
  @inlinable
  public var isScalarValueString: Bool {
    var isAwaitingTrail = false
    for unit in self {
      if UTF16.isTrailSurrogate(unit) {
        guard isAwaitingTrail else { return false }
        isAwaitingTrail = false
      } else {
        guard !isAwaitingTrail else { return false }
        isAwaitingTrail = UTF16.isLeadSurrogate(unit)
      }
    }
    return !isAwaitingTrail
  }

  /// These code units as a scalar value string: each lone surrogate becomes U+FFFD.
  ///
  /// https://infra.spec.whatwg.org/#javascript-string-convert
  @inlinable
  public func convertedToScalarValueString() -> String {
    String(decoding: self, as: UTF16.self)
  }
}
