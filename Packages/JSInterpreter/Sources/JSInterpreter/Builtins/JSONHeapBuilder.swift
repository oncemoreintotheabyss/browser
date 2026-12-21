import Infra
import JSHeap

/// Builds heap values straight from JSON text, for Infra's JSON text parser: the one JSON
/// parser in the repo. It holds the runtime while the text is parsed. Nothing here runs user
/// code, so nothing it makes needs a root until the parse returns.
///
/// With `keepsRecords`, every value also gets a JSON Parse Record, for a reviver.
struct JSONHeapBuilder: JSONValueBuilder, ~Copyable {
  /// A value made, with its record when records are kept.
  struct Parsed {
    let value: JSValue
    let record: JSONParseRecord?
  }

  /// An array's elements so far, and their records.
  struct ArrayBuilder {
    var elements: [JSValue] = []
    var records: [JSONParseRecord] = []
  }

  /// An object being filled, and its entries' records.
  struct ObjectBuilder {
    let object: JSObject
    var entries: [PropertyKey: JSONParseRecord] = [:]
  }

  var runtime: JSRuntime
  /// The text being parsed, for a primitive's source in its record.
  let units: [UInt16]
  let keepsRecords: Bool
  /// Every value and key the records hold, to be rooted while a reviver runs.
  private(set) var recordValues: [JSValue] = []

  init(runtime: consuming JSRuntime, units: [UInt16], keepsRecords: Bool) {
    self.runtime = runtime
    self.units = units
    self.keepsRecords = keepsRecords
  }

  mutating func makeBoolean(_ boolean: Bool, source: Range<Int>) -> Parsed {
    primitive(.boolean(boolean), source: source)
  }

  mutating func makeNull(source: Range<Int>) -> Parsed {
    primitive(.null, source: source)
  }

  mutating func makeNumber(_ number: Double, source: Range<Int>) -> Parsed {
    primitive(.number(number), source: source)
  }

  mutating func makeString(_ units: [UInt16], source: Range<Int>) -> Parsed {
    primitive(.string(runtime.heap.makeString(units)), source: source)
  }

  func beginList() -> ArrayBuilder {
    ArrayBuilder()
  }

  func append(_ element: Parsed, to list: inout ArrayBuilder) {
    list.elements.append(element.value)
    if let record = element.record { list.records.append(record) }
  }

  mutating func endList(_ list: ArrayBuilder) throws(JSONBuildFailure) -> Parsed {
    let prototype = runtime.currentRealm.arrayPrototype
    guard let array = try? runtime.makeArray(list.elements, prototype: prototype) else {
      throw JSONBuildFailure(message: "Array too long")
    }
    return recorded(.object(array)) { JSONParseRecord(value: $0, elements: list.records) }
  }

  mutating func beginMap() -> ObjectBuilder {
    ObjectBuilder(object: runtime.heap.makeObject(prototype: runtime.currentRealm.objectPrototype))
  }

  mutating func set(_ key: [UInt16], to value: Parsed, in map: inout ObjectBuilder) {
    let propertyKey = runtime.heap.propertyKey(runtime.heap.makeString(key))
    _ = try? runtime.heap.createDataProperty(map.object, propertyKey, value.value)
    guard keepsRecords else { return }
    map.entries[propertyKey] = value.record
    recordValues.append(runtime.keyValue(propertyKey))
  }

  mutating func endMap(_ map: ObjectBuilder) -> Parsed {
    recorded(.object(map.object)) { JSONParseRecord(value: $0, entries: map.entries) }
  }

  private mutating func primitive(_ value: JSValue, source: Range<Int>) -> Parsed {
    let text = units[source]
    return recorded(value) { JSONParseRecord(value: $0, source: text) }
  }

  /// `value`, with the record `makeRecord` gives when records are kept.
  private mutating func recorded(
    _ value: JSValue,
    _ makeRecord: (JSValue) -> JSONParseRecord
  ) -> Parsed {
    guard keepsRecords else { return Parsed(value: value, record: nil) }
    recordValues.append(value)
    return Parsed(value: value, record: makeRecord(value))
  }
}
