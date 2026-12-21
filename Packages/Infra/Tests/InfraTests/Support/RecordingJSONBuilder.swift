import Infra

/// A JSON value builder that records each call the parser makes, as a line of text: what was
/// made, its code units in hex, and its source range.
struct RecordingJSONBuilder: JSONValueBuilder {
  var events: [String] = []

  mutating func makeBoolean(_ boolean: Bool, source: Range<Int>) {
    events.append("boolean \(boolean) \(source)")
  }

  mutating func makeNull(source: Range<Int>) {
    events.append("null \(source)")
  }

  mutating func makeNumber(_ number: Double, source: Range<Int>) {
    events.append("number \(number) \(source)")
  }

  mutating func makeString(_ units: [UInt16], source: Range<Int>) {
    events.append("string \(Self.hex(units)) \(source)")
  }

  mutating func beginList() {
    events.append("beginList")
  }

  mutating func append(_ element: Void, to list: inout Void) {
    events.append("append")
  }

  mutating func endList(_ list: Void) {
    events.append("endList")
  }

  mutating func beginMap() {
    events.append("beginMap")
  }

  mutating func set(_ key: [UInt16], to value: Void, in map: inout Void) {
    events.append("set \(Self.hex(key))")
  }

  mutating func endMap(_ map: Void) {
    events.append("endMap")
  }

  private static func hex(_ units: [UInt16]) -> String {
    units.map { String($0, radix: 16) }.joined(separator: " ")
  }
}
