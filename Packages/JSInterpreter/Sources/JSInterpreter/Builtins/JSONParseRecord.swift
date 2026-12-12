import JSHeap

/// A JSON Parse Record: a value JSON.parse made, with the source text of a
/// primitive, and the records of an array's elements or an object's
/// entries, so a reviver can be given the source of a value it has not
/// replaced.
///
/// The json-parse-with-source proposal: <https://tc39.es/proposal-json-parse-with-source/>
final class JSONParseRecord {
  let value: JSValue
  let source: ArraySlice<UInt16>?
  let elements: [JSONParseRecord]
  let entries: [PropertyKey: JSONParseRecord]

  init(
    value: JSValue,
    source: ArraySlice<UInt16>? = nil,
    elements: [JSONParseRecord] = [],
    entries: [PropertyKey: JSONParseRecord] = [:]
  ) {
    self.value = value
    self.source = source
    self.elements = elements
    self.entries = entries
  }
}
