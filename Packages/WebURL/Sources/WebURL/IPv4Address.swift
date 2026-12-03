extension WebURL {
  /// An IPv4 address: a 32-bit unsigned integer.
  /// https://url.spec.whatwg.org/#concept-ipv4
  public struct IPv4Address: Sendable, Hashable {
    /// The address as one number, most significant octet first.
    public var value: UInt32

    public init(value: UInt32) {
      self.value = value
    }

    /// The dotted-decimal form, for example `192.168.0.1`.
    /// https://url.spec.whatwg.org/#concept-ipv4-serializer
    public var serialized: String {
      let octets = [value >> 24, (value >> 16) & 0xFF, (value >> 8) & 0xFF, value & 0xFF]
      return octets.map { String($0) }.joined(separator: ".")
    }
  }
}
