import JSHeap

/// RegExp.escape (ECMA-262 section 22.2.5.1).
extension JSRuntime {
  /// RegExp.escape ( S ): the string as a pattern that matches it exactly.
  ///
  /// ECMA-262 section 22.2.5.1: <https://tc39.es/ecma262/#sec-regexp.escape>
  static func regExpEscape(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue
  {
    guard let string = runtime.argument(call, 0).string else {
      throw runtime.makeError(.typeError, "RegExp.escape requires a string")
    }
    let units = Array(runtime.heap.codeUnits(of: string))
    var result: [UInt16] = []
    var position = 0
    while position < units.count {
      let (codePoint, count) = codePoint(in: units, at: position)
      let isLeadingAlphanumeric =
        result.isEmpty
        && ((0x30...0x39).contains(codePoint) || (0x41...0x5A).contains(codePoint)
          || (0x61...0x7A).contains(codePoint))
      result +=
        isLeadingAlphanumeric
        ? hexEscape(codePoint)
        : encodeForRegExpEscape(codePoint, units[position..<position + count])
      position += count
    }
    return runtime.stringValue(result)
  }

  /// EncodeForRegExpEscape ( c ).
  ///
  /// ECMA-262 section 22.2.5.1.1: <https://tc39.es/ecma262/#sec-encodeforregexpescape>
  static func encodeForRegExpEscape(_ codePoint: UInt32, _ units: ArraySlice<UInt16>) -> [UInt16] {
    let syntaxCharacters = Array("^$\\.*+?()[]{}|/".utf16)
    if codePoint < 0x80, syntaxCharacters.contains(UInt16(codePoint)) {
      return [0x5C, UInt16(codePoint)]
    }
    let controlEscapes: [UInt32: Character] = [
      0x09: "t", 0x0A: "n", 0x0B: "v", 0x0C: "f", 0x0D: "r",
    ]
    if let letter = controlEscapes[codePoint] { return [0x5C] + Array(String(letter).utf16) }
    let otherPunctuators = Array(",-=<>#&!%:;@~'`\"".utf16)
    let isPunctuator = codePoint < 0x80 && otherPunctuators.contains(UInt16(codePoint))
    let isSpace = codePoint <= 0xFFFF && isWhiteSpaceOrLineTerminator(UInt16(codePoint))
    let isLoneSurrogate = (0xD800...0xDFFF).contains(codePoint)
    guard isPunctuator || isSpace || isLoneSurrogate else { return Array(units) }
    if codePoint <= 0xFF { return hexEscape(codePoint) }
    return units.flatMap { unit in
      let hex = String(unit, radix: 16)
      return Array(("\\u" + String(repeating: "0", count: 4 - hex.count) + hex).utf16)
    }
  }

  /// `\x` and two hexadecimal digits.
  static func hexEscape(_ codePoint: UInt32) -> [UInt16] {
    let hex = String(codePoint, radix: 16)
    return Array(("\\x" + String(repeating: "0", count: max(2 - hex.count, 0)) + hex).utf16)
  }
}
