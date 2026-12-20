/// Infra's ordering of byte sequences, byte by byte, with a prefix sorting before the longer
/// sequence it begins.
///
/// https://infra.spec.whatwg.org/#byte-less-than
extension Sequence<UInt8> {
  /// Whether these bytes sort before `other`, byte by byte.
  ///
  /// https://infra.spec.whatwg.org/#byte-less-than
  public func isByteLessThan(_ other: some Sequence<UInt8>) -> Bool {
    lexicographicallyPrecedes(other)
  }
}
