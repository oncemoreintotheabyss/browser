import Infra
import JSHeap

/// What JSON.parse read from a text: its value, and with records kept, the value's record and
/// every value and key the records hold.
struct JSONParsedText {
  let value: JSValue
  let record: JSONParseRecord?
  let recordValues: [JSValue]
}

extension JSRuntime {
  /// Deeper nesting than this is a SyntaxError rather than a native stack overflow in the
  /// reviver's recursion.
  static let maximumJSONDepth = 2_000

  /// The value of `units` as JSON text, built in the heap by Infra's JSON text parser, or the
  /// reason it is not JSON. The runtime is lent to the parser's builder while it runs.
  mutating func parseJSONText(
    _ units: [UInt16],
    keepsRecords: Bool
  ) throws(JSONTextFailure) -> JSONParsedText {
    var builder = JSONHeapBuilder(runtime: self, units: units, keepsRecords: keepsRecords)
    let parsed: Result<JSONHeapBuilder.Parsed, JSONTextFailure>
    do {
      parsed = .success(try builder.parseJSONText(units, maximumDepth: Self.maximumJSONDepth))
    } catch {
      parsed = .failure(error)
    }
    let recordValues = builder.recordValues
    self = builder.runtime
    let value = try parsed.get()
    return JSONParsedText(value: value.value, record: value.record, recordValues: recordValues)
  }
}
