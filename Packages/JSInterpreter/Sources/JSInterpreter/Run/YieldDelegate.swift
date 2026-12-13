import JSBytecode
import JSHeap

/// `yield*` in a generator.
extension JSRuntime {
  /// One turn of `yield*`'s loop: sends what the generator was resumed
  /// with to the inner iterator's `next`, `throw`, or `return`. Returns
  /// false with the inner result in `destination`, to be yielded as it is,
  /// or true with the value `yield*` finishes with.
  ///
  /// ECMA-262 section 15.5.5: <https://tc39.es/ecma262/#sec-generator-function-definitions-runtime-semantics-evaluation>
  mutating func delegateStep(_ destination: Register, _ first: Register, _ state: ExecutionState)
    throws(JSThrow) -> Bool
  {
    let iterator = value(first, state)
    let received = value(first.advanced(by: 3), state)
    let mode = value(first.advanced(by: 4), state).number.flatMap(GeneratorResumption.init)
    let innerResult: JSValue
    switch mode ?? .next {
    case .next:
      let next = value(first.advanced(by: 1), state)
      innerResult = try callFunction(next, this: iterator, arguments: [received])
    case .throw:
      let method = try getMethod(iterator, heap.propertyKey("throw"))
      if method.isUndefined {
        try iteratorClose(first, isThrow: false, state)
        throw makeError(.typeError, "The iterator does not provide a 'throw' method")
      }
      innerResult = try callFunction(method, this: iterator, arguments: [received])
    case .return:
      let method = try getMethod(iterator, keys.returnKey)
      if method.isUndefined {
        set(destination, state, received)
        return true
      }
      innerResult = try callFunction(method, this: iterator, arguments: [received])
    }
    guard innerResult.isObject else {
      throw makeError(.typeError, "Iterator result \(display(innerResult)) is not an object")
    }
    if toBoolean(try getValue(innerResult, keys.done)) {
      set(destination, state, try getValue(innerResult, keys.value))
      return true
    }
    set(destination, state, innerResult)
    return false
  }

  /// One turn of `yield*` in an async generator, up to the Await: calls
  /// the inner iterator's `next`, `throw`, or `return` with what the
  /// generator was resumed with, and puts the result in `destination`.
  /// Returns true when the inner iterator has no `throw` or `return` for
  /// the resumption, which the code after the jump handles.
  ///
  /// ECMA-262 section 15.5.5: <https://tc39.es/ecma262/#sec-generator-function-definitions-runtime-semantics-evaluation>
  mutating func asyncDelegateStep(
    _ destination: Register, _ first: Register, _ state: ExecutionState
  ) throws(JSThrow) -> Bool {
    let iterator = value(first, state)
    let received = value(first.advanced(by: 3), state)
    let mode =
      value(first.advanced(by: 4), state).number.flatMap(GeneratorResumption.init) ?? .next
    let method: JSValue
    switch mode {
    case .next: method = value(first.advanced(by: 1), state)
    case .throw: method = try getMethod(iterator, heap.propertyKey("throw"))
    case .return: method = try getMethod(iterator, keys.returnKey)
    }
    if method.isUndefined, mode != .next { return true }
    set(destination, state, try callFunction(method, this: iterator, arguments: [received]))
    return false
  }
}
