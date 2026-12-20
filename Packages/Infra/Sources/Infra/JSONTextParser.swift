/// The JSON text grammar (ECMA-404, as `JSON.parse` reads it), from UTF-16 code units into
/// Infra values. It is the repo's one JSON parser.
///
/// https://tc39.es/ecma262/#sec-json.parse
struct JSONTextParser {
  let units: [UInt16]
  var position = 0
  var depth = 0

  /// Deeper nesting of lists and maps than this fails rather than overflow the stack.
  static let maximumDepth = 512

  /// The text is not JSON.
  struct Failure: Error {}

  init(_ units: [UInt16]) {
    self.units = units
  }

  /// The one value of the whole text, with only white space around it.
  mutating func parseText() throws(Failure) -> InfraValue {
    let value = try parseValue()
    skipWhiteSpace()
    guard position == units.count else { throw Failure() }
    return value
  }

  /// The code unit at the position, or nil at the end.
  var current: UInt16? {
    position < units.count ? units[position] : nil
  }

  mutating func skipWhiteSpace() {
    while let unit = current, [0x09, 0x0A, 0x0D, 0x20].contains(unit) {
      position += 1
    }
  }

  /// Moves past `unit`, which must be next.
  mutating func expect(_ unit: UInt16) throws(Failure) {
    guard current == unit else { throw Failure() }
    position += 1
  }

  private mutating func expect(_ literal: String) throws(Failure) {
    for unit in literal.utf16 { try expect(unit) }
  }

  private mutating func parseValue() throws(Failure) -> InfraValue {
    skipWhiteSpace()
    guard let unit = current else { throw Failure() }
    switch unit {
    case 0x7B: return .orderedMap(try parseOrderedMap())
    case 0x5B: return .list(try parseList())
    case 0x22: return .string(try parseString())
    case 0x74:
      try expect("true")
      return .boolean(true)
    case 0x66:
      try expect("false")
      return .boolean(false)
    case 0x6E:
      try expect("null")
      return .null
    case 0x2D, 0x30...0x39: return .number(try parseNumber())
    default: throw Failure()
    }
  }

  /// Moves past the `[` or `{` that opens a list or map, counting the nesting.
  private mutating func enter() throws(Failure) {
    depth += 1
    guard depth <= Self.maximumDepth else { throw Failure() }
    position += 1
    skipWhiteSpace()
  }

  private mutating func parseList() throws(Failure) -> [InfraValue] {
    try enter()
    defer { depth -= 1 }
    var elements: [InfraValue] = []
    if current == 0x5D {
      position += 1
      return elements
    }
    while true {
      elements.append(try parseValue())
      skipWhiteSpace()
      if current == 0x5D {
        position += 1
        return elements
      }
      try expect(0x2C)
    }
  }

  /// An object's members as a map. A key that comes again replaces the earlier value where it
  /// stands, and array indices come first, as `JSON.parse` leaves an object's properties.
  private mutating func parseOrderedMap() throws(Failure) -> InfraValue.OrderedMap {
    try enter()
    defer { depth -= 1 }
    var entries: [InfraValue.OrderedMap.Entry] = []
    var indexOfKey: [[UInt8]: Int] = [:]
    if current == 0x7D {
      position += 1
      return InfraValue.OrderedMap(uniqueEntries: entries)
    }
    while true {
      skipWhiteSpace()
      guard current == 0x22 else { throw Failure() }
      let key = try parseString()
      skipWhiteSpace()
      try expect(0x3A)
      let value = try parseValue()
      if let index = indexOfKey[Array(key.utf8)] {
        entries[index].value = value
      } else {
        indexOfKey[Array(key.utf8)] = entries.count
        entries.append(InfraValue.OrderedMap.Entry(key: key, value: value))
      }
      skipWhiteSpace()
      if current == 0x7D {
        position += 1
        let map = InfraValue.OrderedMap(uniqueEntries: entries)
        return InfraValue.OrderedMap(uniqueEntries: map.entriesInPropertyOrder)
      }
      try expect(0x2C)
    }
  }
}
