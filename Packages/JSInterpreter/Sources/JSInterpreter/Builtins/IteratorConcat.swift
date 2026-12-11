import JSHeap

/// Iterator.concat, an Iterator Helper that yields every value of each
/// iterable in turn (ECMA-262 section 27.1.3.2.2).
extension JSRuntime {
  /// Iterator.concat ( ...items ): every item must be an object with an
  /// @@iterator method, which is read now and called when its turn comes.
  ///
  /// ECMA-262 section 27.1.3.2.2: <https://tc39.es/ecma262/#sec-iterator.concat>
  static func iteratorConcat(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let scope = runtime.heap.openRootScope()
    defer { runtime.heap.closeRootScope(scope) }
    var sources: [JSValue] = []
    for item in runtime.arguments(call) {
      guard item.isObject else {
        throw runtime.makeError(
          .typeError, "Iterator.concat: \(runtime.display(item)) is not an object")
      }
      let method = try runtime.getMethod(item, .symbol(runtime.symbols.iterator))
      guard !method.isUndefined else {
        throw runtime.makeError(
          .typeError, "Iterator.concat: \(runtime.display(item)) is not iterable")
      }
      _ = runtime.heap.root(method)
      sources += [method, item]
    }
    var record = IteratorHelperRecord(
      iterator: .undefined, next: .undefined, kind: .concat, argument: .undefined)
    record.sources = sources
    return runtime.makeIteratorHelper(record)
  }

  /// concat's closure: the next value of the current iterable's iterator,
  /// opening the next iterable's when one is done.
  mutating func stepConcat(_ helper: JSObject, _ record: inout IteratorHelperRecord)
    throws(JSThrow) -> JSValue?
  {
    while true {
      try countStep()
      if record.inner.isObject {
        if let value = try iteratorStepValue(record.inner, next: record.innerNext) {
          return value
        }
        record.inner = .undefined
        record.innerNext = .undefined
      }
      let position = Int(record.counter)
      guard position + 1 < record.sources.count else { return nil }
      record.counter += 2
      let iterator = try callFunction(
        record.sources[position], this: record.sources[position + 1], arguments: [])
      guard let object = iterator.object else {
        throw makeError(.typeError, "Iterator.concat: the iterator is not an object")
      }
      (record.inner, record.innerNext) = try iteratorDirect(object)
      saveIteratorHelper(helper, record)
    }
  }
}
