import JSHeap
import JSNumerics

/// The JSON text grammar (ECMA-404, as ECMA-262 section 25.5.1 uses it),
/// read from UTF-16 code units straight into heap values. Nothing here runs
/// user code, so nothing it makes needs a root until it returns.
struct JSONParser {
  let units: [UInt16]
  var position = 0
  var depth = 0

  /// Whether to make a parse record for every value, for a reviver.
  var keepsRecords = false
  /// The record of the value parsed last.
  private(set) var record: JSONParseRecord?
  /// Every value and key the records hold, to be rooted while a reviver
  /// runs.
  private(set) var recordValues: [JSValue] = []

  /// Deeper nesting than this is a SyntaxError rather than a native stack
  /// overflow.
  static let maximumDepth = 2_000

  /// Why the text is not JSON, and where.
  struct Failure: Error {
    let message: String
  }

  init(_ units: [UInt16]) {
    self.units = units
  }

  /// The one value of the whole text, with only white space around it.
  mutating func parseText(_ runtime: inout JSRuntime) throws(Failure) -> JSValue {
    let value = try parseValue(&runtime)
    skipWhiteSpace()
    guard position == units.count else { throw failure("Unexpected text after the JSON value") }
    return value
  }

  private func failure(_ message: String) -> Failure {
    Failure(message: "\(message) at position \(position)")
  }

  private mutating func skipWhiteSpace() {
    while position < units.count, [0x09, 0x0A, 0x0D, 0x20].contains(units[position]) {
      position += 1
    }
  }

  private mutating func expect(_ literal: String) throws(Failure) {
    for unit in literal.utf16 {
      guard position < units.count, units[position] == unit else {
        throw failure("Unexpected token")
      }
      position += 1
    }
  }

  private mutating func parseValue(_ runtime: inout JSRuntime) throws(Failure) -> JSValue {
    skipWhiteSpace()
    guard position < units.count else { throw failure("Unexpected end of JSON input") }
    let start = position
    let value: JSValue
    switch units[position] {
    case 0x7B: return try parseObject(&runtime)
    case 0x5B: return try parseArray(&runtime)
    case 0x22: value = .string(runtime.heap.makeString(try parseString()))
    case 0x74:
      try expect("true")
      value = .true
    case 0x66:
      try expect("false")
      value = .false
    case 0x6E:
      try expect("null")
      value = .null
    case 0x2D, 0x30...0x39: value = .number(try parseNumber())
    default: throw failure("Unexpected token")
    }
    if keepsRecords { keep(JSONParseRecord(value: value, source: units[start..<position])) }
    return value
  }

  private mutating func keep(_ newRecord: JSONParseRecord) {
    record = newRecord
    recordValues.append(newRecord.value)
  }

  private mutating func enter() throws(Failure) {
    depth += 1
    guard depth <= Self.maximumDepth else { throw failure("JSON nested too deeply") }
    position += 1
    skipWhiteSpace()
  }

  private mutating func parseObject(_ runtime: inout JSRuntime) throws(Failure) -> JSValue {
    try enter()
    let object = runtime.heap.makeObject(prototype: runtime.currentRealm.objectPrototype)
    var entries: [PropertyKey: JSONParseRecord] = [:]
    if position < units.count, units[position] == 0x7D {
      position += 1
    } else {
      try parseMembers(of: object, into: &entries, &runtime)
    }
    depth -= 1
    if keepsRecords { keep(JSONParseRecord(value: .object(object), entries: entries)) }
    return .object(object)
  }

  /// The members of an object up to its `}`, with their records when
  /// records are kept.
  private mutating func parseMembers(
    of object: JSObject,
    into entries: inout [PropertyKey: JSONParseRecord],
    _ runtime: inout JSRuntime
  ) throws(Failure) {
    while true {
      skipWhiteSpace()
      guard position < units.count, units[position] == 0x22 else {
        throw failure("Expected a property name")
      }
      let key = runtime.heap.propertyKey(runtime.heap.makeString(try parseString()))
      skipWhiteSpace()
      try expect(":")
      let value = try parseValue(&runtime)
      _ = try? runtime.heap.createDataProperty(object, key, value)
      if keepsRecords {
        entries[key] = record
        recordValues.append(runtime.keyValue(key))
      }
      skipWhiteSpace()
      guard position < units.count else { throw failure("Unexpected end of JSON input") }
      position += 1
      if units[position - 1] == 0x7D { return }
      guard units[position - 1] == 0x2C else { throw failure("Expected ',' or '}'") }
    }
  }

  private mutating func parseArray(_ runtime: inout JSRuntime) throws(Failure) -> JSValue {
    try enter()
    var elements: [JSValue] = []
    var elementRecords: [JSONParseRecord] = []
    if position < units.count, units[position] == 0x5D {
      position += 1
    } else {
      while true {
        elements.append(try parseValue(&runtime))
        if keepsRecords, let record { elementRecords.append(record) }
        skipWhiteSpace()
        guard position < units.count else { throw failure("Unexpected end of JSON input") }
        position += 1
        if units[position - 1] == 0x5D { break }
        guard units[position - 1] == 0x2C else { throw failure("Expected ',' or ']'") }
      }
    }
    depth -= 1
    let array = try? runtime.makeArray(elements, prototype: runtime.currentRealm.arrayPrototype)
    guard let array else { throw failure("Array too long") }
    if keepsRecords { keep(JSONParseRecord(value: .object(array), elements: elementRecords)) }
    return .object(array)
  }

  /// A string literal, without its quotes, escapes decoded.
  private mutating func parseString() throws(Failure) -> [UInt16] {
    position += 1
    var result: [UInt16] = []
    while position < units.count {
      let unit = units[position]
      position += 1
      switch unit {
      case 0x22: return result
      case 0x5C: result.append(try parseEscape())
      case 0x00..<0x20: throw failure("Bad control character in string literal")
      default: result.append(unit)
      }
    }
    throw failure("Unterminated string in JSON")
  }

  private mutating func parseEscape() throws(Failure) -> UInt16 {
    guard position < units.count else { throw failure("Bad escaped character") }
    let unit = units[position]
    position += 1
    switch unit {
    case 0x22, 0x2F, 0x5C: return unit
    case 0x62: return 0x08
    case 0x66: return 0x0C
    case 0x6E: return 0x0A
    case 0x72: return 0x0D
    case 0x74: return 0x09
    case 0x75:
      guard position + 4 <= units.count,
        let value = UInt16(
          String(decoding: units[position..<position + 4], as: UTF16.self), radix: 16),
        units[position..<position + 4].allSatisfy({ $0 < 0x80 })
      else { throw failure("Bad Unicode escape") }
      position += 4
      return value
    default: throw failure("Bad escaped character")
    }
  }

  /// A number: `-`? (`0` | [1-9][0-9]*) (`.` [0-9]+)? ([eE] [+-]? [0-9]+)?
  private mutating func parseNumber() throws(Failure) -> Double {
    let start = position
    if units[position] == 0x2D { position += 1 }
    guard position < units.count, isDigit(units[position]) else {
      throw failure("No number after minus sign")
    }
    if units[position] == 0x30 {
      position += 1
    } else {
      skipDigits()
    }
    if position < units.count, units[position] == 0x2E {
      position += 1
      guard position < units.count, isDigit(units[position]) else {
        throw failure("Unterminated fractional number")
      }
      skipDigits()
    }
    if position < units.count, units[position] == 0x65 || units[position] == 0x45 {
      position += 1
      if position < units.count, units[position] == 0x2B || units[position] == 0x2D {
        position += 1
      }
      guard position < units.count, isDigit(units[position]) else {
        throw failure("Exponent part is missing a number")
      }
      skipDigits()
    }
    return stringToNumber(units[start..<position])
  }

  private func isDigit(_ unit: UInt16) -> Bool {
    (0x30...0x39).contains(unit)
  }

  private mutating func skipDigits() {
    while position < units.count, isDigit(units[position]) { position += 1 }
  }
}
