/// Infra's ordering of strings by UTF-16 code units, which sorting in the web platform uses
/// rather than code points.
///
/// https://infra.spec.whatwg.org/#code-unit-less-than
extension String {
  /// Whether this string sorts before `other`, code unit by code unit.
  ///
  /// https://infra.spec.whatwg.org/#code-unit-less-than
  public func isCodeUnitLessThan(_ other: String) -> Bool {
    utf16.lexicographicallyPrecedes(other.utf16)
  }
}
