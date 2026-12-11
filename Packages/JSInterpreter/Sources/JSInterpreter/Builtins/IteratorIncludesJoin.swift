import JSHeap
import JSNumerics

/// Iterator.prototype.includes and join, from the iterator-includes and
/// Iterator.prototype.join proposals.
extension JSRuntime {
  mutating func installIteratorIncludesJoin(_ prototype: JSObject, _ context: RealmContext) {
    defineMethod(prototype, "includes", 1, context, Self.iteratorIncludes)
    defineMethod(prototype, "join", 1, context, Self.iteratorJoin)
  }

  /// Iterator.prototype.includes ( searchElement [ , skippedElements ] ):
  /// whether a value after the first `skippedElements` is SameValueZero to
  /// `searchElement`. The count is not coerced: it must be an integral
  /// Number from 0 to 2^53 - 1, or Infinity.
  ///
  /// Proposal: <https://tc39.es/proposal-iterator-includes/>
  static func iteratorIncludes(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let object = try runtime.thisObject(call, "Iterator.prototype.includes")
    let toSkip = try runtime.skippedElements(runtime.argument(call, 1), closing: call.this)
    let target = runtime.argument(call, 0)
    let (iterator, next) = try runtime.iteratorDirect(object)
    let scope = runtime.heap.openRootScope()
    defer { runtime.heap.closeRootScope(scope) }
    _ = runtime.heap.root(next)
    var skipped = 0.0
    while true {
      try runtime.countStep()
      guard let value = try runtime.iteratorStepValue(iterator, next: next) else { return .false }
      if skipped < toSkip {
        skipped += 1
      } else if runtime.heap.sameValueZero(value, target) {
        try runtime.closeIterator(iterator)
        return .true
      }
    }
  }

  /// includes' `skippedElements`, or the TypeError or RangeError it
  /// throws after closing the iterator.
  private mutating func skippedElements(_ value: JSValue, closing iterator: JSValue)
    throws(JSThrow) -> Double
  {
    if value.isUndefined { return 0 }
    guard let number = value.number, number.isInfinite || toIntegerOrInfinity(number) == number
    else {
      closeIteratorAfterThrow(iterator)
      throw makeError(.typeError, "Iterator.prototype.includes: skippedElements is not an integer")
    }
    if number < 0 || (number.isFinite && number > Double(maximumSafeInteger)) {
      closeIteratorAfterThrow(iterator)
      throw makeError(.rangeError, "Iterator.prototype.includes: skippedElements is out of range")
    }
    return number
  }

  /// Iterator.prototype.join ( separator ): the values as strings, null
  /// and undefined as empty ones, with `separator` (a comma by default)
  /// between them.
  ///
  /// Proposal: <https://github.com/tc39/proposal-iterator-join>
  static func iteratorJoin(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue
  {
    let object = try runtime.thisObject(call, "Iterator.prototype.join")
    let separatorValue = runtime.argument(call, 0)
    var separator: [UInt16] = [0x2C]
    if !separatorValue.isUndefined {
      do {
        separator = try runtime.stringUnits(separatorValue)
      } catch {
        runtime.closeIteratorAfterThrow(call.this)
        throw error
      }
    }
    let (iterator, next) = try runtime.iteratorDirect(object)
    let scope = runtime.heap.openRootScope()
    defer { runtime.heap.closeRootScope(scope) }
    _ = runtime.heap.root(next)
    var units: [UInt16] = []
    var isFirst = true
    while true {
      try runtime.countStep()
      guard let value = try runtime.iteratorStepValue(iterator, next: next) else {
        return runtime.stringValue(units)
      }
      if !isFirst { units += separator }
      isFirst = false
      if value.isNullish { continue }
      do {
        units += try runtime.stringUnits(value)
      } catch {
        runtime.closeIteratorAfterThrow(iterator)
        throw error
      }
    }
  }
}
