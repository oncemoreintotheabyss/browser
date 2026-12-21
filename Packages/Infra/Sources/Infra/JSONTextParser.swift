/// The JSON text grammar (ECMA-404, as `JSON.parse` reads it), from UTF-16 code units into
/// whatever values a `JSONValueBuilder` makes. It is the repo's one JSON parser.
///
/// It keeps the lists and maps it is inside on a stack of its own rather than recursing, so
/// that deep nesting costs heap, not the caller's thread stack.
///
/// https://tc39.es/ecma262/#sec-json.parse
struct JSONTextParser {
  let units: [UInt16]
  let maximumDepth: Int
  var position = 0

  init(_ units: [UInt16], maximumDepth: Int) {
    self.units = units
    self.maximumDepth = maximumDepth
  }

  /// The one value of the whole text, with only white space around it.
  mutating func parseText<Builder: JSONValueBuilder & ~Copyable>(
    _ builder: inout Builder
  ) throws(JSONTextFailure) -> Builder.Value {
    var open: OpenContainers<Builder> = []
    while true {
      guard let value = try parseValue(&builder, opening: &open) else { continue }
      guard let whole = try complete(value, &builder, open: &open) else { continue }
      skipWhiteSpace()
      guard position == units.count else { throw failure("Unexpected text after the JSON value") }
      return whole
    }
  }

  /// The code unit at the position, or nil at the end.
  var current: UInt16? {
    position < units.count ? units[position] : nil
  }

  func failure(_ message: String) -> JSONTextFailure {
    JSONTextFailure(message: message, position: position)
  }

  mutating func skipWhiteSpace() {
    while let unit = current, [0x09, 0x0A, 0x0D, 0x20].contains(unit) {
      position += 1
    }
  }

  mutating func expect(_ literal: String) throws(JSONTextFailure) {
    for unit in literal.utf16 {
      guard current == unit else { throw failure("Unexpected token") }
      position += 1
    }
  }

  /// The next value, or nil where it is a list or map that `open` now holds, unfinished.
  private mutating func parseValue<Builder: JSONValueBuilder & ~Copyable>(
    _ builder: inout Builder,
    opening open: inout OpenContainers<Builder>
  ) throws(JSONTextFailure) -> Builder.Value? {
    skipWhiteSpace()
    guard let unit = current else { throw failure("Unexpected end of JSON input") }
    let start = position
    switch unit {
    case 0x7B: return try openMap(&builder, open: &open)
    case 0x5B: return try openList(&builder, open: &open)
    case 0x22:
      let string = try parseString()
      return builder.makeString(string, source: start..<position)
    case 0x74:
      try expect("true")
      return builder.makeBoolean(true, source: start..<position)
    case 0x66:
      try expect("false")
      return builder.makeBoolean(false, source: start..<position)
    case 0x6E:
      try expect("null")
      return builder.makeNull(source: start..<position)
    case 0x2D, 0x30...0x39:
      let number = try parseNumber()
      return builder.makeNumber(number, source: start..<position)
    default: throw failure("Unexpected token")
    }
  }
}
