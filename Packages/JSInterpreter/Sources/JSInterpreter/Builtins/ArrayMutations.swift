import JSHeap

/// The Array.prototype methods that change the array in place
/// (ECMA-262 section 23.1.3).
extension JSRuntime {
  mutating func installArrayMutations(_ prototype: JSObject, _ context: RealmContext) {
    defineMethod(prototype, "copyWithin", 2, context, Self.arrayCopyWithin)
    defineMethod(prototype, "fill", 1, context, Self.arrayFill)
    defineMethod(prototype, "pop", 0, context, Self.arrayPop)
    defineMethod(prototype, "push", 1, context, Self.arrayPush)
    defineMethod(prototype, "reverse", 0, context, Self.arrayReverse)
    defineMethod(prototype, "shift", 0, context, Self.arrayShift)
    defineMethod(prototype, "sort", 1, context, Self.arraySort)
    defineMethod(prototype, "splice", 2, context, Self.arraySplice)
    defineMethod(prototype, "unshift", 1, context, Self.arrayUnshift)
  }

  /// Sets `length` with Set ( O, "length", len, true ).
  mutating func setLength(_ object: JSObject, _ length: Int) throws(JSThrow) {
    try setOrThrow(object, keys.length, .number(Double(length)))
  }

  /// Moves the element at `from` to `to`, or deletes `to` when there is
  /// none: the step `shift`, `unshift`, `splice`, and `copyWithin` repeat.
  mutating func moveElement(_ object: JSObject, from: Int, to destination: Int) throws(JSThrow) {
    try countStep()
    if try hasElement(object, from) {
      let value = try element(object, from)
      try setOrThrow(object, indexKey(destination), value)
    } else {
      try deletePropertyOrThrow(object, indexKey(destination))
    }
  }

  /// Array.prototype.push ( ...items ).
  static func arrayPush(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue {
    let scope = runtime.heap.openRootScope()
    defer { runtime.heap.closeRootScope(scope) }
    let (object, length) = try runtime.thisArrayLike(call)
    let items = runtime.arguments(call)
    guard length + items.count <= maximumSafeLength else { throw runtime.tooLong() }
    for (offset, item) in items.enumerated() {
      try runtime.countStep()
      try runtime.setOrThrow(object, runtime.indexKey(length + offset), item)
    }
    try runtime.setLength(object, length + items.count)
    return .number(Double(length + items.count))
  }

  /// Array.prototype.pop ( ).
  static func arrayPop(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue {
    let scope = runtime.heap.openRootScope()
    defer { runtime.heap.closeRootScope(scope) }
    let (object, length) = try runtime.thisArrayLike(call)
    guard length > 0 else {
      try runtime.setLength(object, 0)
      return .undefined
    }
    let value = try runtime.element(object, length - 1)
    _ = runtime.heap.root(value)
    try runtime.deletePropertyOrThrow(object, runtime.indexKey(length - 1))
    try runtime.setLength(object, length - 1)
    return value
  }

  /// Array.prototype.shift ( ).
  static func arrayShift(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue {
    let scope = runtime.heap.openRootScope()
    defer { runtime.heap.closeRootScope(scope) }
    let (object, length) = try runtime.thisArrayLike(call)
    guard length > 0 else {
      try runtime.setLength(object, 0)
      return .undefined
    }
    let first = try runtime.element(object, 0)
    _ = runtime.heap.root(first)
    for index in 1..<max(length, 1) {
      try runtime.moveElement(object, from: index, to: index - 1)
    }
    try runtime.deletePropertyOrThrow(object, runtime.indexKey(length - 1))
    try runtime.setLength(object, length - 1)
    return first
  }

  /// Array.prototype.unshift ( ...items ).
  static func arrayUnshift(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue
  {
    let scope = runtime.heap.openRootScope()
    defer { runtime.heap.closeRootScope(scope) }
    let (object, length) = try runtime.thisArrayLike(call)
    let items = runtime.arguments(call)
    if !items.isEmpty {
      guard length + items.count <= maximumSafeLength else { throw runtime.tooLong() }
      for index in stride(from: length - 1, through: 0, by: -1) {
        try runtime.moveElement(object, from: index, to: index + items.count)
      }
      for (offset, item) in items.enumerated() {
        try runtime.setOrThrow(object, runtime.indexKey(offset), item)
      }
    }
    try runtime.setLength(object, length + items.count)
    return .number(Double(length + items.count))
  }

  /// Array.prototype.reverse ( ).
  static func arrayReverse(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue
  {
    let scope = runtime.heap.openRootScope()
    defer { runtime.heap.closeRootScope(scope) }
    let (object, length) = try runtime.thisArrayLike(call)
    let lowerSlot = runtime.heap.root(.undefined)
    let upperSlot = runtime.heap.root(.undefined)
    var lower = 0
    while lower < length / 2 {
      try runtime.countStep()
      let upper = length - lower - 1
      let lowerExists = try runtime.hasElement(object, lower)
      let lowerValue = lowerExists ? try runtime.element(object, lower) : .undefined
      runtime.heap[lowerSlot] = lowerValue
      let upperExists = try runtime.hasElement(object, upper)
      let upperValue = upperExists ? try runtime.element(object, upper) : .undefined
      runtime.heap[upperSlot] = upperValue
      if upperExists {
        try runtime.setOrThrow(object, runtime.indexKey(lower), upperValue)
      } else if lowerExists {
        try runtime.deletePropertyOrThrow(object, runtime.indexKey(lower))
      }
      if lowerExists {
        try runtime.setOrThrow(object, runtime.indexKey(upper), lowerValue)
      } else if upperExists {
        try runtime.deletePropertyOrThrow(object, runtime.indexKey(upper))
      }
      lower += 1
    }
    return .object(object)
  }

  /// Array.prototype.fill ( value [ , start [ , end ] ] ).
  static func arrayFill(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue {
    let scope = runtime.heap.openRootScope()
    defer { runtime.heap.closeRootScope(scope) }
    let (object, length) = try runtime.thisArrayLike(call)
    let start = try runtime.relativeIndex(runtime.argument(call, 1), length: length, undefined: 0)
    let end = try runtime.relativeIndex(
      runtime.argument(call, 2), length: length, undefined: length)
    for index in start..<max(end, start) {
      try runtime.countStep()
      try runtime.setOrThrow(object, runtime.indexKey(index), runtime.argument(call, 0))
    }
    return .object(object)
  }

  /// Array.prototype.copyWithin ( target, start [ , end ] ).
  static func arrayCopyWithin(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let scope = runtime.heap.openRootScope()
    defer { runtime.heap.closeRootScope(scope) }
    let (object, length) = try runtime.thisArrayLike(call)
    let target = try runtime.relativeIndex(runtime.argument(call, 0), length: length, undefined: 0)
    let start = try runtime.relativeIndex(runtime.argument(call, 1), length: length, undefined: 0)
    let end = try runtime.relativeIndex(
      runtime.argument(call, 2), length: length, undefined: length)
    let count = min(end - start, length - target)
    guard count > 0 else { return .object(object) }
    let backward = start < target && target < start + count
    for step in 0..<count {
      let offset = backward ? count - 1 - step : step
      try runtime.moveElement(object, from: start + offset, to: target + offset)
    }
    return .object(object)
  }
}
