/// Encode ( string, extraUnescaped ): every code point outside the unreserved
/// URI characters and `extraUnescaped` as `%XX` escapes of its UTF-8 bytes.
/// Nil for a lone surrogate, which has no UTF-8 encoding.
///
/// ECMA-262 section 19.2.6.5: <https://tc39.es/ecma262/#sec-encode>
enum URIEncoding {
  /// The URI reserved characters encodeURI leaves alone.
  static let reservedAndNumberSign = Set(";/?:@&=+$,#".utf16)

  /// The unreserved URI marks, which neither function escapes.
  private static let marks = Set("-_.!~*'()".utf16)

  static func encode(_ units: [UInt16], extraUnescaped: Set<UInt16>) -> [UInt16]? {
    var result: [UInt16] = []
    var position = 0
    while position < units.count {
      let unit = units[position]
      if isUnreserved(unit) || extraUnescaped.contains(unit) {
        result.append(unit)
        position += 1
        continue
      }
      let (codePoint, count) = JSRuntime.codePoint(in: units, at: position)
      guard let scalar = Unicode.Scalar(codePoint) else { return nil }
      for byte in String(scalar).utf8 {
        result += escape(byte)
      }
      position += count
    }
    return result
  }

  /// `%` and the byte as two uppercase hexadecimal digits.
  static func escape(_ byte: UInt8) -> [UInt16] {
    let digits = Array("0123456789ABCDEF".utf16)
    return [0x25, digits[Int(byte >> 4)], digits[Int(byte & 0xF)]]
  }

  private static func isUnreserved(_ unit: UInt16) -> Bool {
    switch unit {
    case 0x30...0x39, 0x41...0x5A, 0x61...0x7A: true
    default: marks.contains(unit)
    }
  }
}
