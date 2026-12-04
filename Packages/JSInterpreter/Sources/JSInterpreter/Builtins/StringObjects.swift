import JSHeap

/// String exotic objects (ECMA-262 section 10.4.3).
extension JSRuntime {
  /// StringCreate ( value, prototype ): an object with [[StringData]] whose
  /// `length` and code-unit indices are own read-only properties.
  ///
  /// The specification computes the index properties on demand in
  /// [[GetOwnProperty]], [[DefineOwnProperty]], and [[OwnPropertyKeys]].
  /// They are made up front here instead, as non-writable, enumerable,
  /// non-configurable data properties: every observable answer is the same,
  /// at the cost of one property per code unit.
  ///
  /// ECMA-262 section 10.4.3.4: <https://tc39.es/ecma262/#sec-stringcreate>
  mutating func makeStringObject(_ string: JSString, prototype: JSObject) -> JSObject {
    let object = makeObject(prototype: prototype, slots: .stringData, values: [.string(string)])
    let units = Array(heap.codeUnits(of: string))
    for (index, unit) in units.enumerated() {
      _ = try? heap.defineOwnProperty(
        object, .index(UInt32(index)),
        .data(
          .string(heap.makeString([unit])), writable: false, enumerable: true, configurable: false))
    }
    _ = try? heap.defineOwnProperty(
      object, keys.length,
      .data(.number(Double(units.count)), writable: false, enumerable: false, configurable: false))
    return object
  }
}
