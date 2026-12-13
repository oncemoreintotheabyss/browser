import JSHeap
import JSNumerics

/// Array.prototype.sort and toSorted (ECMA-262 sections 23.1.3.30 and
/// 23.1.3.34), with a stable merge sort whose comparisons may throw.
extension JSRuntime {
  /// Array.prototype.sort ( comparator ).
  ///
  /// ECMA-262 section 23.1.3.30: <https://tc39.es/ecma262/#sec-array.prototype.sort>
  static func arraySort(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue {
    let comparator = try runtime.comparatorArgument(call, "Array.prototype.sort")
    let scope = runtime.heap.openRootScope()
    defer { runtime.heap.closeRootScope(scope) }
    let (object, length) = try runtime.thisArrayLike(call)
    var items: [JSValue] = []
    for index in 0..<length {
      try runtime.countStep()
      guard try runtime.hasElement(object, index) else { continue }
      let value = try runtime.element(object, index)
      _ = runtime.heap.root(value)
      items.append(value)
    }
    let sorted = try runtime.mergeSort(items, comparator)
    for (index, value) in sorted.enumerated() {
      try runtime.setOrThrow(object, runtime.indexKey(index), value)
    }
    for index in sorted.count..<max(length, sorted.count) {
      try runtime.countStep()
      try runtime.deletePropertyOrThrow(object, runtime.indexKey(index))
    }
    return .object(object)
  }

  /// Array.prototype.toSorted ( comparator ).
  ///
  /// ECMA-262 section 23.1.3.34: <https://tc39.es/ecma262/#sec-array.prototype.tosorted>
  static func arrayToSorted(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue
  {
    let comparator = try runtime.comparatorArgument(call, "Array.prototype.toSorted")
    let scope = runtime.heap.openRootScope()
    defer { runtime.heap.closeRootScope(scope) }
    let (object, length) = try runtime.thisArrayLike(call)
    let result = try runtime.arrayCreate(length)
    _ = runtime.heap.root(.object(result))
    var items: [JSValue] = []
    for index in 0..<length {
      try runtime.countStep()
      let value = try runtime.element(object, index)
      _ = runtime.heap.root(value)
      items.append(value)
    }
    let sorted = try runtime.mergeSort(items, comparator)
    for (index, value) in sorted.enumerated() {
      try runtime.createDataPropertyOrThrow(result, runtime.indexKey(index), value)
    }
    return .object(result)
  }

  /// The comparator argument: undefined or a function.
  mutating func comparatorArgument(_ call: HostCall, _ method: String) throws(JSThrow)
    -> JSValue
  {
    let comparator = argument(call, 0)
    if !comparator.isUndefined, !heap.isCallable(comparator) {
      throw makeError(.typeError, "\(method): the comparator must be a function or undefined")
    }
    return comparator
  }

  /// A stable bottom-up merge sort with SortCompare, or with a typed
  /// array's comparison of Numbers when `numeric` is set.
  mutating func mergeSort(_ items: [JSValue], _ comparator: JSValue, numeric: Bool = false)
    throws(JSThrow) -> [JSValue]
  {
    var current = items
    var width = 1
    while width < current.count {
      var merged: [JSValue] = []
      merged.reserveCapacity(current.count)
      var start = 0
      while start < current.count {
        let middle = min(start + width, current.count)
        let end = min(start + 2 * width, current.count)
        var left = start
        var right = middle
        while left < middle, right < end {
          let order =
            numeric && comparator.isUndefined
            ? numericOrder(current[right], current[left])
            : try sortCompare(current[right], current[left], comparator)
          if order < 0 {
            merged.append(current[right])
            right += 1
          } else {
            merged.append(current[left])
            left += 1
          }
        }
        merged += current[left..<middle]
        merged += current[right..<end]
        start = end
      }
      current = merged
      width *= 2
    }
    return current
  }

  /// SortCompare ( x, y ): undefined last, then the comparator's answer
  /// (NaN as 0), or the strings' code units in order.
  ///
  /// ECMA-262 section 23.1.3.30.2: <https://tc39.es/ecma262/#sec-sortcompare>
  mutating func sortCompare(_ first: JSValue, _ second: JSValue, _ comparator: JSValue)
    throws(JSThrow) -> Double
  {
    try countStep()
    switch (first.isUndefined, second.isUndefined) {
    case (true, true): return 0
    case (true, false): return 1
    case (false, true): return -1
    case (false, false): break
    }
    if !comparator.isUndefined {
      let result = try toNumber(
        callFunction(comparator, this: .undefined, arguments: [first, second]))
      return result.isNaN ? 0 : result
    }
    let left = try stringUnits(first)
    let right = try stringUnits(second)
    if left == right { return 0 }
    return left.lexicographicallyPrecedes(right) ? -1 : 1
  }

  /// A typed array's SortCompare without a comparator: NaN last, -0
  /// before +0, then numeric order; BigInts in numeric order.
  ///
  /// ECMA-262 section 23.2.4.7: <https://tc39.es/ecma262/#sec-typedarray-sortcompare>
  func numericOrder(_ first: JSValue, _ second: JSValue) -> Double {
    if let leftBigInt = first.bigInt, let rightBigInt = second.bigInt {
      let left = heap.value(of: leftBigInt)
      let right = heap.value(of: rightBigInt)
      return left < right ? -1 : right < left ? 1 : 0
    }
    let left = first.number ?? .nan
    let right = second.number ?? .nan
    if left.isNaN { return right.isNaN ? 0 : 1 }
    if right.isNaN { return -1 }
    if left != right { return left < right ? -1 : 1 }
    if left == 0, left.sign != right.sign { return left.sign == .minus ? -1 : 1 }
    return 0
  }
}
