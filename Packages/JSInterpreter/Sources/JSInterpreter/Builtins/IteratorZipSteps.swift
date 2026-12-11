import JSHeap

/// IteratorZip's closure: one value from each iterator per step, ended by
/// the mode when one of them is done.
///
/// Proposal: <https://tc39.es/proposal-joint-iteration/#sec-IteratorZip>
extension JSRuntime {
  mutating func stepZip(_ record: inout IteratorHelperRecord) throws(JSThrow) -> JSValue? {
    let count = record.sources.count / 4
    if count == 0 { return nil }
    let mode = ZipMode(rawValue: Int(record.argument.number ?? 0)) ?? .shortest
    let scope = heap.openRootScope()
    defer { heap.closeRootScope(scope) }
    var results: [JSValue] = []
    for index in 0..<count {
      let base = index * 4
      if record.sources[base].isNull {
        results.append(record.sources[base + 2])
        continue
      }
      let value: JSValue?
      do {
        value = try iteratorStepValue(record.sources[base], next: record.sources[base + 1])
      } catch {
        record.sources[base] = .null
        throw closeAllAfterThrow(Self.zipIterators(record.sources), error)
      }
      if let value {
        _ = heap.root(value)
        results.append(value)
        continue
      }
      record.sources[base] = .null
      switch mode {
      case .shortest:
        try closeAll(Self.zipIterators(record.sources))
        return nil
      case .strict:
        try finishStrictZip(&record, doneAt: index)
        return nil
      case .longest:
        if Self.zipIterators(record.sources).isEmpty { return nil }
        results.append(record.sources[base + 2])
      }
    }
    return try zipResults(record, results)
  }

  /// "strict" mode when an iterator is done: every other one must be done
  /// at the same step, or the rest are closed and a TypeError thrown.
  private mutating func finishStrictZip(_ record: inout IteratorHelperRecord, doneAt index: Int)
    throws(JSThrow)
  {
    if index != 0 {
      throw closeAllAfterThrow(Self.zipIterators(record.sources), zipLengthError())
    }
    for base in stride(from: 4, to: record.sources.count, by: 4) {
      let result: JSValue?
      do {
        result = try iteratorStep(record.sources[base], next: record.sources[base + 1])
      } catch {
        record.sources[base] = .null
        throw closeAllAfterThrow(Self.zipIterators(record.sources), error)
      }
      if result != nil {
        throw closeAllAfterThrow(Self.zipIterators(record.sources), zipLengthError())
      }
      record.sources[base] = .null
    }
  }

  private mutating func zipLengthError() -> JSThrow {
    makeError(.typeError, "Iterator.zip: the iterators in strict mode differ in length")
  }

  /// finishResults: an array for zip, an object with the keys and no
  /// prototype for zipKeyed.
  private mutating func zipResults(_ record: IteratorHelperRecord, _ results: [JSValue])
    throws(JSThrow) -> JSValue
  {
    guard record.kind == .zipKeyed else { return try arrayFromList(results) }
    let object = heap.makeObject(prototype: nil)
    for (index, value) in results.enumerated() {
      let key = try toPropertyKey(record.sources[index * 4 + 3])
      try createDataPropertyOrThrow(object, key, value)
    }
    return .object(object)
  }
}
