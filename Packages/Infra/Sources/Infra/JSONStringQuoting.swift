/// QuoteJSONString: a string in double quotes, with the quote, the backslash, the C0
/// controls, and lone surrogates escaped, the five with short forms as `\b`, `\t`, `\n`, `\f`,
/// and `\r`, the rest as `\u` and four lowercase hex digits. Everything else, surrogate pairs
/// included, is written as it is.
///
/// https://tc39.es/ecma262/#sec-quotejsonstring
extension Collection<UInt16> {
  /// These code units as a quoted JSON string.
  ///
  /// https://tc39.es/ecma262/#sec-quotejsonstring
  public func quotedJSONString() -> [UInt16] {
    let units = Array(self)
    var result: [UInt16] = [0x22]
    var position = 0
    while position < units.count {
      let unit = units[position]
      position += 1
      switch unit {
      case 0x08: result += [0x5C, 0x62]
      case 0x09: result += [0x5C, 0x74]
      case 0x0A: result += [0x5C, 0x6E]
      case 0x0C: result += [0x5C, 0x66]
      case 0x0D: result += [0x5C, 0x72]
      case 0x22: result += [0x5C, 0x22]
      case 0x5C: result += [0x5C, 0x5C]
      case 0x00..<0x20: result += escaped(unit)
      case 0xD800...0xDBFF where position < units.count && UTF16.isTrailSurrogate(units[position]):
        result += [unit, units[position]]
        position += 1
      case 0xD800...0xDFFF: result += escaped(unit)
      default: result.append(unit)
      }
    }
    result.append(0x22)
    return result
  }

  /// `\u` and the four lowercase hex digits of `unit`.
  private func escaped(_ unit: UInt16) -> [UInt16] {
    let digits = String(unit, radix: 16)
    let padded = String(repeating: "0", count: 4 - digits.count) + digits
    return [0x5C, 0x75] + Array(padded.utf16)
  }
}

/// `string` as a quoted JSON string. A `String` holds no lone surrogate, so none is escaped.
func quotedJSONString(_ string: String) -> String {
  String(decoding: string.utf16.quotedJSONString(), as: UTF16.self)
}
