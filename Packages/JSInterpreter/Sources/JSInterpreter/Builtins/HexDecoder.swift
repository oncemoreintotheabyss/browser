/// FromHex: decodes pairs of hexadecimal digits up to a number of bytes,
/// keeping the bytes read before an error.
///
/// ECMA-262 section 23.3.3.3: <https://tc39.es/ecma262/#sec-fromhex>
enum HexDecoder {
  static func decode(_ units: [UInt16], maximumLength: Int = .max) -> DecodedBytes {
    var result = DecodedBytes()
    if !units.count.isMultiple(of: 2) {
      result.isMalformed = true
      return result
    }
    while result.read < units.count, result.bytes.count < maximumLength {
      guard let high = digit(units[result.read]), let low = digit(units[result.read + 1]) else {
        result.isMalformed = true
        return result
      }
      result.read += 2
      result.bytes.append(high << 4 | low)
    }
    return result
  }

  /// The value of a hexadecimal digit, or nil if the code unit is not one.
  static func digit(_ unit: UInt16) -> UInt8? {
    switch unit {
    case 0x30...0x39: UInt8(unit - 0x30)
    case 0x41...0x46: UInt8(unit - 0x41 + 10)
    case 0x61...0x66: UInt8(unit - 0x61 + 10)
    default: nil
    }
  }
}
