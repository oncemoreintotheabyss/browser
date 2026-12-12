import JSHeap

/// JSON.rawJSON and JSON.isRawJSON: a frozen object whose `rawJSON` text
/// JSON.stringify writes as it is.
///
/// The json-parse-with-source proposal: <https://tc39.es/proposal-json-parse-with-source/>
extension JSRuntime {
  /// JSON.rawJSON ( text ).
  static func jsonRawJSON(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue {
    let units = try runtime.stringUnits(runtime.argument(call, 0))
    let whiteSpace: [UInt16] = [0x09, 0x0A, 0x0D, 0x20]
    guard let first = units.first, let last = units.last,
      !whiteSpace.contains(first), !whiteSpace.contains(last)
    else {
      throw runtime.makeError(
        .syntaxError, "JSON.rawJSON: the text is empty or starts or ends with white space")
    }
    if first == 0x7B || first == 0x5B {
      throw runtime.makeError(.syntaxError, "JSON.rawJSON: the text is an object or an array")
    }
    var parser = JSONParser(units)
    do {
      _ = try parser.parseText(&runtime)
    } catch {
      throw runtime.makeError(.syntaxError, "JSON.rawJSON: \(error.message)")
    }
    let scope = runtime.heap.openRootScope()
    defer { runtime.heap.closeRootScope(scope) }
    let object = runtime.heap.makeObject(prototype: nil)
    _ = runtime.heap.root(.object(object))
    runtime.heap.setInternalSlots(
      InternalSlots(kind: InternalSlotKind.isRawJSON.rawValue, values: []), of: object)
    let text = runtime.stringValue(units)
    try runtime.createDataPropertyOrThrow(object, runtime.heap.propertyKey("rawJSON"), text)
    _ = try runtime.setIntegrityLevel(object, frozen: true)
    return .object(object)
  }

  /// JSON.isRawJSON ( O ).
  static func jsonIsRawJSON(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    .boolean(runtime.hasSlots(runtime.argument(call, 0), .isRawJSON))
  }
}
