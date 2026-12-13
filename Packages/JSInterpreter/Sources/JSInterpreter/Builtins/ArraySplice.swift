import JSHeap

/// Array.prototype.splice (ECMA-262 section 23.1.3.31).
extension JSRuntime {
  /// Array.prototype.splice ( start, deleteCount, ...items ).
  ///
  /// ECMA-262 section 23.1.3.31: <https://tc39.es/ecma262/#sec-array.prototype.splice>
  static func arraySplice(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue {
    let scope = runtime.heap.openRootScope()
    defer { runtime.heap.closeRootScope(scope) }
    let (object, length) = try runtime.thisArrayLike(call)
    let start = try runtime.relativeIndex(runtime.argument(call, 0), length: length, undefined: 0)
    let items = Array(runtime.arguments(call).dropFirst(2))
    let deleteCount: Int
    switch call.argumentCount {
    case 0: deleteCount = 0
    case 1: deleteCount = length - start
    default:
      let count = try runtime.integerArgument(call, 1)
      deleteCount = Int(min(max(count, 0), Double(length - start)))
    }
    guard length + items.count - deleteCount <= maximumSafeLength else { throw runtime.tooLong() }
    let removed = try runtime.arraySpeciesCreate(object, length: deleteCount)
    _ = runtime.heap.root(.object(removed))
    for offset in 0..<deleteCount {
      try runtime.countStep()
      guard try runtime.hasElement(object, start + offset) else { continue }
      let value = try runtime.element(object, start + offset)
      try runtime.createDataPropertyOrThrow(removed, runtime.indexKey(offset), value)
    }
    try runtime.setLength(removed, deleteCount)
    try runtime.shiftTail(
      object, length: length, start: start, deleteCount: deleteCount, itemCount: items.count)
    for (offset, item) in items.enumerated() {
      try runtime.setOrThrow(object, runtime.indexKey(start + offset), item)
    }
    try runtime.setLength(object, length - deleteCount + items.count)
    return .object(removed)
  }

  /// Moves the elements after the deleted ones to just after where the
  /// inserted ones will go, deleting what is left past the new end.
  private mutating func shiftTail(
    _ object: JSObject,
    length: Int,
    start: Int,
    deleteCount: Int,
    itemCount: Int
  ) throws(JSThrow) {
    if itemCount < deleteCount {
      for index in start..<max(length - deleteCount, start) {
        try moveElement(object, from: index + deleteCount, to: index + itemCount)
      }
      for index in stride(from: length, to: length - deleteCount + itemCount, by: -1) {
        try countStep()
        try deletePropertyOrThrow(object, indexKey(index - 1))
      }
    } else if itemCount > deleteCount {
      for index in stride(from: length - deleteCount, to: start, by: -1) {
        try moveElement(object, from: index + deleteCount - 1, to: index + itemCount - 1)
      }
    }
  }
}
