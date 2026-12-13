import JSHeap

/// The Array.prototype methods that call a function for each element
/// (ECMA-262 section 23.1.3).
extension JSRuntime {
  mutating func installArrayCallbacks(_ prototype: JSObject, _ context: RealmContext) {
    defineMethod(prototype, "every", 1, context, Self.arrayEvery)
    defineMethod(prototype, "filter", 1, context, Self.arrayFilter)
    defineMethod(prototype, "find", 1, context, Self.arrayFind(last: false, index: false))
    defineMethod(prototype, "findIndex", 1, context, Self.arrayFind(last: false, index: true))
    defineMethod(prototype, "findLast", 1, context, Self.arrayFind(last: true, index: false))
    defineMethod(prototype, "findLastIndex", 1, context, Self.arrayFind(last: true, index: true))
    defineMethod(prototype, "forEach", 1, context, Self.arrayForEach)
    defineMethod(prototype, "map", 1, context, Self.arrayMap)
    defineMethod(prototype, "reduce", 1, context, Self.arrayReduce(fromEnd: false))
    defineMethod(prototype, "reduceRight", 1, context, Self.arrayReduce(fromEnd: true))
    defineMethod(prototype, "some", 1, context, Self.arraySome)
  }

  /// `this`, its length, and the callback: how the callback methods start.
  private struct ElementVisit {
    var object: JSObject
    var length: Int
    var callback: JSValue
    var thisArgument: JSValue
  }

  /// ToObject of `this` (rooted for the caller's scope), its length, and
  /// the callback, which must be callable.
  private mutating func elementVisit(_ call: HostCall, _ method: String) throws(JSThrow)
    -> ElementVisit
  {
    let (object, length) = try thisArrayLike(call)
    let callback = try callableArgument(call, 0, method)
    return ElementVisit(
      object: object, length: length, callback: callback, thisArgument: argument(call, 1))
  }

  /// Calls the callback for each element that exists, in order, until
  /// `body` returns false.
  private mutating func forEachElement(
    _ visit: ElementVisit,
    _ body: (inout JSRuntime, Int, JSValue, JSValue) throws(JSThrow) -> Bool
  ) throws(JSThrow) {
    for index in 0..<visit.length {
      try countStep()
      guard try hasElement(visit.object, index) else { continue }
      let value = try element(visit.object, index)
      let arguments = [value, .number(Double(index)), .object(visit.object)]
      let result = try callFunction(visit.callback, this: visit.thisArgument, arguments: arguments)
      guard try body(&self, index, value, result) else { return }
    }
  }

  /// Array.prototype.every ( callback [ , thisArg ] ).
  static func arrayEvery(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue {
    let scope = runtime.heap.openRootScope()
    defer { runtime.heap.closeRootScope(scope) }
    let visit = try runtime.elementVisit(call, "Array.prototype.every")
    var answer = true
    try runtime.forEachElement(visit) { runtime, _, _, result in
      answer = runtime.toBoolean(result)
      return answer
    }
    return .boolean(answer)
  }

  /// Array.prototype.some ( callback [ , thisArg ] ).
  static func arraySome(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue {
    let scope = runtime.heap.openRootScope()
    defer { runtime.heap.closeRootScope(scope) }
    let visit = try runtime.elementVisit(call, "Array.prototype.some")
    var answer = false
    try runtime.forEachElement(visit) { runtime, _, _, result in
      answer = runtime.toBoolean(result)
      return !answer
    }
    return .boolean(answer)
  }

  /// Array.prototype.forEach ( callback [ , thisArg ] ).
  static func arrayForEach(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue
  {
    let scope = runtime.heap.openRootScope()
    defer { runtime.heap.closeRootScope(scope) }
    let visit = try runtime.elementVisit(call, "Array.prototype.forEach")
    try runtime.forEachElement(visit) { _, _, _, _ in true }
    return .undefined
  }

  /// Array.prototype.map ( callback [ , thisArg ] ).
  static func arrayMap(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue {
    let scope = runtime.heap.openRootScope()
    defer { runtime.heap.closeRootScope(scope) }
    let visit = try runtime.elementVisit(call, "Array.prototype.map")
    let result = try runtime.arraySpeciesCreate(visit.object, length: visit.length)
    _ = runtime.heap.root(.object(result))
    try runtime.forEachElement(visit) { runtime, index, _, mapped throws(JSThrow) in
      try runtime.createDataPropertyOrThrow(result, runtime.indexKey(index), mapped)
      return true
    }
    return .object(result)
  }

  /// Array.prototype.filter ( callback [ , thisArg ] ).
  static func arrayFilter(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue {
    let scope = runtime.heap.openRootScope()
    defer { runtime.heap.closeRootScope(scope) }
    let visit = try runtime.elementVisit(call, "Array.prototype.filter")
    let result = try runtime.arraySpeciesCreate(visit.object, length: 0)
    _ = runtime.heap.root(.object(result))
    var count = 0
    try runtime.forEachElement(visit) { runtime, _, value, selected throws(JSThrow) in
      guard runtime.toBoolean(selected) else { return true }
      try runtime.createDataPropertyOrThrow(result, runtime.indexKey(count), value)
      count += 1
      return true
    }
    return .object(result)
  }

  /// The positions 0..<length, forward or backward, without making them.
  static func positions(_ length: Int, fromEnd: Bool) -> StrideThrough<Int> {
    fromEnd
      ? stride(from: length - 1, through: 0, by: -1) : stride(from: 0, through: length - 1, by: 1)
  }

  /// Array.prototype.find, findIndex, findLast, and findLastIndex:
  /// FindViaPredicate, which visits holes too.
  ///
  /// ECMA-262 section 23.1.3.12.1: <https://tc39.es/ecma262/#sec-findviapredicate>
  static func arrayFind(last: Bool, index: Bool) -> HostFunction {
    { runtime, call throws(JSThrow) in
      let scope = runtime.heap.openRootScope()
      defer { runtime.heap.closeRootScope(scope) }
      let visit = try runtime.elementVisit(call, "Array.prototype.find")
      for position in positions(visit.length, fromEnd: last) {
        try runtime.countStep()
        let value = try runtime.element(visit.object, position)
        let arguments = [value, .number(Double(position)), .object(visit.object)]
        let found = try runtime.callFunction(
          visit.callback, this: visit.thisArgument, arguments: arguments)
        if runtime.toBoolean(found) { return index ? .number(Double(position)) : value }
      }
      return index ? .number(-1) : .undefined
    }
  }

  /// Array.prototype.reduce and reduceRight.
  static func arrayReduce(fromEnd: Bool) -> HostFunction {
    { runtime, call throws(JSThrow) in
      let scope = runtime.heap.openRootScope()
      defer { runtime.heap.closeRootScope(scope) }
      let (object, length) = try runtime.thisArrayLike(call)
      let callback = try runtime.callableArgument(call, 0, "Array.prototype.reduce")
      let accumulator = runtime.heap.root(.empty)
      if call.argumentCount > 1 { runtime.heap[accumulator] = runtime.argument(call, 1) }
      for position in positions(length, fromEnd: fromEnd) {
        try runtime.countStep()
        guard try runtime.hasElement(object, position) else { continue }
        let value = try runtime.element(object, position)
        if runtime.heap[accumulator].isEmpty {
          runtime.heap[accumulator] = value
          continue
        }
        let arguments = [
          runtime.heap[accumulator], value, .number(Double(position)), .object(object),
        ]
        runtime.heap[accumulator] = try runtime.callFunction(
          callback, this: .undefined, arguments: arguments)
      }
      guard !runtime.heap[accumulator].isEmpty else {
        throw runtime.makeError(.typeError, "Reduce of empty array with no initial value")
      }
      return runtime.heap[accumulator]
    }
  }
}
