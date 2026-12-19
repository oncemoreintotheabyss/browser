/// Infra's byte case operations: only the bytes of A to Z and a to z change.
///
/// https://infra.spec.whatwg.org/#byte-lowercase
extension Sequence<UInt8> {
  /// https://infra.spec.whatwg.org/#byte-lowercase
  public func byteLowercased() -> [UInt8] {
    map { (0x41...0x5A).contains($0) ? $0 + 0x20 : $0 }
  }

  /// https://infra.spec.whatwg.org/#byte-uppercase
  public func byteUppercased() -> [UInt8] {
    map { (0x61...0x7A).contains($0) ? $0 - 0x20 : $0 }
  }

  /// Whether these bytes and `other` are the same once both are byte-lowercased.
  ///
  /// https://infra.spec.whatwg.org/#byte-case-insensitive
  public func isByteCaseInsensitiveMatch(_ other: some Sequence<UInt8>) -> Bool {
    byteLowercased() == other.byteLowercased()
  }
}
