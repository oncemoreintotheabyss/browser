/// HPACK's integers, which QPACK uses too (RFC 9204 section 4.1.1): a value that fits in an
/// N-bit prefix of one octet, or the prefix all ones followed by the rest, seven bits to an
/// octet, least significant first.
///
/// https://www.rfc-editor.org/rfc/rfc7541#section-5.1
public enum HPACKInteger {
  /// The largest integer decoded: more than any length, index, or table size needs, and far
  /// from overflowing.
  public static let maximum = 1 << 30

  /// Appends `value` with an N-bit prefix, the octet's other bits set to `flags`.
  public static func encode(_ value: Int, prefixBits: Int, flags: UInt8, into output: inout [UInt8])
  {
    let prefixMaximum = (1 << prefixBits) - 1
    guard value >= prefixMaximum else {
      output.append(flags | UInt8(value))
      return
    }
    output.append(flags | UInt8(prefixMaximum))
    var rest = value - prefixMaximum
    while rest >= 128 {
      output.append(UInt8(rest % 128) | 0x80)
      rest /= 128
    }
    output.append(UInt8(rest))
  }

  /// Reads an integer with an N-bit prefix at `index`, moving past it.
  public static func decode(_ bytes: [UInt8], at index: inout Int, prefixBits: Int)
    throws(HPACKError)
    -> Int
  {
    guard index < bytes.count else { throw .truncated }
    let prefixMaximum = (1 << prefixBits) - 1
    var value = Int(bytes[index]) & prefixMaximum
    index += 1
    guard value == prefixMaximum else { return value }
    var shift = 0
    while true {
      guard index < bytes.count else { throw .truncated }
      let byte = bytes[index]
      index += 1
      value += Int(byte & 0x7F) << shift
      guard value <= maximum, shift <= 28 else { throw .integerOverflow }
      if byte & 0x80 == 0 { return value }
      shift += 7
    }
  }
}
