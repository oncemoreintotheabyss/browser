import JSHeap
import JSNumerics

/// The lazy methods of %Iterator.prototype% that return an Iterator Helper:
/// `drop`, `filter`, `flatMap`, `map`, and `take` (ECMA-262 section
/// 27.1.4).
extension JSRuntime {
  mutating func installIteratorHelperMethods(_ prototype: JSObject, _ context: RealmContext) {
    defineMethod(prototype, "drop", 1, context, Self.iteratorCountHelper(.drop))
    defineMethod(prototype, "filter", 1, context, Self.iteratorCallbackHelper(.filter))
    defineMethod(prototype, "flatMap", 1, context, Self.iteratorCallbackHelper(.flatMap))
    defineMethod(prototype, "map", 1, context, Self.iteratorCallbackHelper(.map))
    defineMethod(prototype, "take", 1, context, Self.iteratorCountHelper(.take))
  }

  /// Iterator.prototype.filter, flatMap, and map: the callback must be
  /// callable, or the iterator is closed and a TypeError thrown.
  static func iteratorCallbackHelper(_ kind: IteratorHelperKind) -> HostFunction {
    { runtime, call throws(JSThrow) in
      let object = try runtime.thisObject(call, "Iterator.prototype.\(kind)")
      let callback = runtime.argument(call, 0)
      guard runtime.heap.isCallable(callback) else {
        runtime.closeIteratorAfterThrow(call.this)
        throw runtime.makeError(
          .typeError, "Iterator.prototype.\(kind): \(runtime.display(callback)) is not a function")
      }
      let (iterator, next) = try runtime.iteratorDirect(object)
      return runtime.makeIteratorHelper(
        IteratorHelperRecord(iterator: iterator, next: next, kind: kind, argument: callback))
    }
  }

  /// Iterator.prototype.drop and take: the limit must be a number that is
  /// not NaN or negative, or the iterator is closed and a RangeError
  /// thrown.
  static func iteratorCountHelper(_ kind: IteratorHelperKind) -> HostFunction {
    { runtime, call throws(JSThrow) in
      let object = try runtime.thisObject(call, "Iterator.prototype.\(kind)")
      let limit: Double
      do throws(JSThrow) {
        limit = try runtime.toNumber(runtime.argument(call, 0))
      } catch {
        runtime.closeIteratorAfterThrow(call.this)
        throw error
      }
      let integerLimit = toIntegerOrInfinity(limit)
      if limit.isNaN || integerLimit < 0
        || (integerLimit.isFinite && integerLimit > Double(maximumSafeInteger))
      {
        runtime.closeIteratorAfterThrow(call.this)
        throw runtime.makeError(
          .rangeError, "Iterator.prototype.\(kind): the limit must be a safe integer or Infinity")
      }
      let (iterator, next) = try runtime.iteratorDirect(object)
      return runtime.makeIteratorHelper(
        IteratorHelperRecord(
          iterator: iterator, next: next, kind: kind, argument: .number(integerLimit)))
    }
  }

  /// Runs a helper's closure from where it is suspended to its next Yield:
  /// the value yielded, or nil when the closure returns.
  mutating func stepIteratorHelper(_ helper: JSObject, _ record: inout IteratorHelperRecord)
    throws(JSThrow) -> JSValue?
  {
    switch record.kind {
    case .drop: return try stepDrop(&record)
    case .filter: return try stepFilter(&record)
    case .flatMap: return try stepFlatMap(helper, &record)
    case .map: return try stepMap(&record)
    case .take: return try stepTake(&record)
    }
  }

  private mutating func stepMap(_ record: inout IteratorHelperRecord) throws(JSThrow) -> JSValue? {
    guard let value = try iteratorStepValue(record.iterator, next: record.next) else { return nil }
    let mapped = try callClosing(record, value)
    record.counter += 1
    return mapped
  }

  private mutating func stepFilter(_ record: inout IteratorHelperRecord) throws(JSThrow)
    -> JSValue?
  {
    while true {
      try countStep()
      guard let value = try iteratorStepValue(record.iterator, next: record.next) else {
        return nil
      }
      let scope = heap.openRootScope()
      defer { heap.closeRootScope(scope) }
      _ = heap.root(value)
      let selected = try callClosing(record, value)
      record.counter += 1
      if toBoolean(selected) { return value }
    }
  }

  private mutating func stepTake(_ record: inout IteratorHelperRecord) throws(JSThrow) -> JSValue? {
    let remaining = record.argument.number ?? 0
    if remaining == 0 {
      try closeIterator(record.iterator)
      return nil
    }
    if remaining.isFinite { record.argument = .number(remaining - 1) }
    return try iteratorStepValue(record.iterator, next: record.next)
  }

  private mutating func stepDrop(_ record: inout IteratorHelperRecord) throws(JSThrow) -> JSValue? {
    while let remaining = record.argument.number, remaining > 0 {
      try countStep()
      if remaining.isFinite { record.argument = .number(remaining - 1) }
      guard try iteratorStepValue(record.iterator, next: record.next) != nil else { return nil }
    }
    return try iteratorStepValue(record.iterator, next: record.next)
  }

  private mutating func stepFlatMap(_ helper: JSObject, _ record: inout IteratorHelperRecord)
    throws(JSThrow) -> JSValue?
  {
    while true {
      try countStep()
      if record.inner.isObject {
        let value: JSValue?
        do {
          value = try iteratorStepValue(record.inner, next: record.innerNext)
        } catch {
          closeIteratorAfterThrow(record.iterator)
          throw error
        }
        if let value { return value }
        record.inner = .undefined
        record.innerNext = .undefined
      }
      guard let value = try iteratorStepValue(record.iterator, next: record.next) else {
        return nil
      }
      let mapped = try callClosing(record, value)
      let scope = heap.openRootScope()
      defer { heap.closeRootScope(scope) }
      _ = heap.root(mapped)
      do {
        (record.inner, record.innerNext) = try iteratorFlattenable(mapped, iteratingStrings: false)
      } catch {
        closeIteratorAfterThrow(record.iterator)
        throw error
      }
      record.counter += 1
      saveIteratorHelper(helper, record)
    }
  }

  /// Calls the helper's callback with a value and the counter, closing the
  /// underlying iterator if it throws (IfAbruptCloseIterator).
  private mutating func callClosing(_ record: IteratorHelperRecord, _ value: JSValue)
    throws(JSThrow) -> JSValue
  {
    do {
      return try callFunction(
        record.argument, this: .undefined, arguments: [value, .number(record.counter)])
    } catch {
      closeIteratorAfterThrow(record.iterator)
      throw error
    }
  }
}
