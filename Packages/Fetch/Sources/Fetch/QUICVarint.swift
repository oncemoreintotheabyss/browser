/// QUIC's variable-length integers (RFC 9000 section 16): the two high bits of the first
/// octet give the length, 1, 2, 4, or 8 octets, and the rest is the value, big-endian.
///
/// https://www.rfc-editor.org/rfc/rfc9000#section-16
enum QUICVarint {
  static let maximum: UInt64 = (1 << 62) - 1

  static func encode(_ value: UInt64) -> [UInt8] {
    switch value {
    case ..<(1 << 6): return [UInt8(value)]
    case ..<(1 << 14): return bytes(value | 0x4000, count: 2)
    case ..<(1 << 30): return bytes(value | 0x8000_0000, count: 4)
    default: return bytes(min(value, maximum) | 0xC000_0000_0000_0000, count: 8)
    }
  }

  /// The integer at `index`, moving past it; nil when the bytes end first.
  static func decode(_ bytes: [UInt8], at index: inout Int) -> UInt64? {
    guard index < bytes.count else { return nil }
    let length = 1 << (bytes[index] >> 6)
    guard bytes.count - index >= length else { return nil }
    var value = UInt64(bytes[index] & 0x3F)
    for offset in 1..<length { value = value << 8 | UInt64(bytes[index + offset]) }
    index += length
    return value
  }

  private static func bytes(_ value: UInt64, count: Int) -> [UInt8] {
    (0..<count).reversed().map { UInt8(truncatingIfNeeded: value >> (8 * $0)) }
  }
}
