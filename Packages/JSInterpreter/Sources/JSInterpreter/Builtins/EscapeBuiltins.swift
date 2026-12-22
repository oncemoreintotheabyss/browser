import JSHeap

/// Annex B's `escape` and `unescape` on the global object (ECMA-262 section B.2.1).
extension JSRuntime {
  mutating func installEscapeBuiltins(_ context: inout RealmContext) {
    let global = context.realm.globalObject
    defineMethod(global, "escape", 1, context, Self.escape)
    defineMethod(global, "unescape", 1, context, Self.unescape)
  }

  /// escape ( string ): every code unit but ASCII letters, digits, and `@*_+-./`
  /// as `%XX`, or `%uXXXX` above 0xFF.
  ///
  /// ECMA-262 section B.2.1.1: <https://tc39.es/ecma262/#sec-escape-string>
  static func escape(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue {
    let units = try runtime.stringUnits(runtime.argument(call, 0))
    let unescapedMarks = Set("@*_+-./".utf16)
    var result: [UInt16] = []
    for unit in units {
      switch unit {
      case 0x30...0x39, 0x41...0x5A, 0x61...0x7A: result.append(unit)
      case _ where unescapedMarks.contains(unit): result.append(unit)
      case 0..<0x100: result += [0x25] + uppercaseHex(unit, digits: 2)
      default: result += [0x25, 0x75] + uppercaseHex(unit, digits: 4)
      }
    }
    return runtime.stringValue(result)
  }

  /// unescape ( string ): every `%XX` and `%uXXXX` escape as its code unit;
  /// anything else, a malformed escape included, as it is.
  ///
  /// ECMA-262 section B.2.1.2: <https://tc39.es/ecma262/#sec-unescape-string>
  static func unescape(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue {
    let units = try runtime.stringUnits(runtime.argument(call, 0))
    var result: [UInt16] = []
    var position = 0
    while position < units.count {
      if units[position] == 0x25, let (unit, length) = escapedUnit(in: units, at: position + 1) {
        result.append(unit)
        position += 1 + length
      } else {
        result.append(units[position])
        position += 1
      }
    }
    return runtime.stringValue(result)
  }

  /// The code unit `uXXXX` or `XX` at `position` stands for, and how many units that took.
  private static func escapedUnit(
    in units: [UInt16], at position: Int
  ) -> (unit: UInt16, length: Int)? {
    if position < units.count, units[position] == 0x75,
      let unit = hexValue(units, from: position + 1, count: 4)
    {
      return (unit, 5)
    }
    guard let unit = hexValue(units, from: position, count: 2) else { return nil }
    return (unit, 2)
  }

  /// The value of `count` hexadecimal digits starting at `position`, or nil if there are not that many.
  private static func hexValue(_ units: [UInt16], from position: Int, count: Int) -> UInt16? {
    guard position + count <= units.count else { return nil }
    var value: UInt16 = 0
    for unit in units[position..<position + count] {
      guard let digit = HexDecoder.digit(unit) else { return nil }
      value = value << 4 | UInt16(digit)
    }
    return value
  }

  /// The last `digits` uppercase hexadecimal digits of the code unit.
  private static func uppercaseHex(_ unit: UInt16, digits: Int) -> [UInt16] {
    let hexDigits = Array("0123456789ABCDEF".utf16)
    return (0..<digits).reversed().map { index in hexDigits[Int(unit >> (4 * index) & 0xF)] }
  }
}
