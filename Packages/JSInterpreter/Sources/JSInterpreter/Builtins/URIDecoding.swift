/// Decode ( string, preserveEscapeSet ): every `%XX` escape sequence as the
/// code point its UTF-8 bytes encode, except an escaped ASCII character in
/// `preserveEscapeSet`, which stays escaped. Nil for a malformed escape or
/// bytes that are not the UTF-8 encoding of one code point.
///
/// ECMA-262 section 19.2.6.6: <https://tc39.es/ecma262/#sec-decode>
enum URIDecoding {
  static func decode(_ units: [UInt16], preserveEscapeSet: Set<UInt16>) -> [UInt16]? {
    var result: [UInt16] = []
    var position = 0
    while position < units.count {
      guard units[position] == 0x25 else {
        result.append(units[position])
        position += 1
        continue
      }
      guard let leadByte = octet(in: units, at: position) else { return nil }
      if leadByte < 0x80, preserveEscapeSet.contains(UInt16(leadByte)) {
        result += units[position..<position + 3]
      } else if leadByte < 0x80 {
        result.append(UInt16(leadByte))
      } else {
        guard let (decoded, count) = sequence(in: units, at: position, leadByte: leadByte) else {
          return nil
        }
        result += decoded
        position += 3 * (count - 1)
      }
      position += 3
    }
    return result
  }

  /// The code point a lead byte and its escaped continuation bytes encode,
  /// as UTF-16, and how many bytes it took.
  private static func sequence(
    in units: [UInt16], at position: Int, leadByte: UInt8
  ) -> (units: [UInt16], count: Int)? {
    let count = (~leadByte).leadingZeroBitCount
    guard (2...4).contains(count) else { return nil }
    var bytes = [leadByte]
    for index in 1..<count {
      guard let byte = octet(in: units, at: position + 3 * index), byte & 0xC0 == 0x80 else {
        return nil
      }
      bytes.append(byte)
    }
    guard let string = String(validating: bytes, as: UTF8.self) else { return nil }
    return (Array(string.utf16), count)
  }

  /// The byte a `%XX` escape at `position` stands for, or nil if there is none.
  private static func octet(in units: [UInt16], at position: Int) -> UInt8? {
    guard position + 2 < units.count, units[position] == 0x25,
      let high = HexDecoder.digit(units[position + 1]),
      let low = HexDecoder.digit(units[position + 2])
    else { return nil }
    return high << 4 | low
  }
}
