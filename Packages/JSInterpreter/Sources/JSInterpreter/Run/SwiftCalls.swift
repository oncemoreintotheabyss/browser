import JSBytecode
import JSHeap

/// Calls made from Swift: the embedder's, a host function's, and the
/// abstract operations that call user code (ToPrimitive, getters and
/// setters). Each starts a nested run loop for an ECMAScript function.
extension JSRuntime {
  /// Call ( F, V, argumentsList ).
  ///
  /// ECMA-262 section 7.3.13: <https://tc39.es/ecma262/#sec-call>
  public mutating func callFunction(_ callee: JSValue, this: JSValue, arguments: [JSValue])
    throws(JSThrow) -> JSValue
  {
    switch heap.callableSlots(of: callee) {
    case nil:
      throw makeError(.typeError, "\(describeForError(callee)) is not a function")
    case .function(let function):
      if function.flags.contains(.classConstructor) {
        throw makeError(.typeError, "A class constructor cannot be called without new")
      }
      return try callCode(
        function, callee: callee, this: this, arguments: arguments, newTarget: .undefined)
    case .host(let host):
      return try callHost(
        host, callee: callee, this: this, arguments: arguments, newTarget: .undefined)
    case .bound(let bound):
      return try callFunction(
        .object(bound.target), this: bound.boundThis, arguments: bound.boundArguments + arguments)
    }
  }

  /// Construct ( F, argumentsList, newTarget ).
  ///
  /// ECMA-262 section 7.3.14: <https://tc39.es/ecma262/#sec-construct>
  public mutating func constructFunction(
    _ constructor: JSValue,
    arguments: [JSValue],
    newTarget: JSValue? = nil
  ) throws(JSThrow) -> JSValue {
    let target = newTarget ?? constructor
    guard heap.isConstructor(constructor) else {
      throw makeError(.typeError, "\(describeForError(constructor)) is not a constructor")
    }
    switch heap.callableSlots(of: constructor) {
    case .function(let function):
      let this: JSValue =
        function.flags.contains(.derived)
        ? .empty : .object(try ordinaryCreateFromConstructor(target, realm: function.realm))
      return try callCode(
        function, callee: constructor, this: this, arguments: arguments, newTarget: target)
    case .host(let host):
      return try callHost(
        host, callee: constructor, this: .undefined, arguments: arguments, newTarget: target)
    case .bound(let bound):
      let boundTarget = JSValue.object(bound.target)
      return try constructFunction(
        boundTarget, arguments: bound.boundArguments + arguments,
        newTarget: target == constructor ? boundTarget : target)
    case nil:
      throw makeError(.typeError, "\(describeForError(constructor)) is not a constructor")
    }
  }

  /// Runs code in a frame of its own on top of the register file, in a
  /// nested run loop.
  mutating func callCode(
    _ function: FunctionSlots,
    callee: JSValue,
    this: JSValue,
    arguments: [JSValue],
    newTarget: JSValue
  ) throws(JSThrow) -> JSValue {
    if nestedRuns >= maximumNestedRuns {
      throw makeError(.rangeError, "Maximum call stack size exceeded")
    }
    nestedRuns += 1
    defer { nestedRuns -= 1 }
    let base = heap.registerCount
    heap.pushRegisters(2 + arguments.count)
    heap[register: base] = callee
    heap[register: base + 1] = this
    for (offset, argument) in arguments.enumerated() {
      heap[register: base + 2 + offset] = argument
    }
    do {
      try pushFrame(
        function, base: base, argumentCount: arguments.count, returnRegister: nil,
        newTarget: newTarget)
    } catch {
      heap.truncateRegisters(to: base)
      throw error
    }
    frames[frames.count - 1].restoreHeight = base
    return try run()
  }

  /// Calls a host function with arguments from Swift, putting them in
  /// registers first so they stay alive.
  mutating func callHost(
    _ host: HostFunctionSlots,
    callee: JSValue,
    this: JSValue,
    arguments: [JSValue],
    newTarget: JSValue
  ) throws(JSThrow) -> JSValue {
    let base = heap.registerCount
    heap.pushRegisters(arguments.count)
    defer { heap.truncateRegisters(to: base) }
    for (offset, argument) in arguments.enumerated() { heap[register: base + offset] = argument }
    let call = HostCall(
      callee: callee, this: this, argumentsBase: base, argumentCount: arguments.count,
      newTarget: newTarget, data: host.data)
    return try callHost(host, call)
  }

  /// OrdinaryCreateFromConstructor with %Object.prototype% as the fallback:
  /// a new object whose prototype is the constructor's `prototype`.
  ///
  /// ECMA-262 section 10.1.13: <https://tc39.es/ecma262/#sec-ordinarycreatefromconstructor>
  mutating func ordinaryCreateFromConstructor(_ constructor: JSValue, realm: UInt32) throws(JSThrow)
    -> JSObject
  {
    var prototype = realms[Int(realm)].objectPrototype
    if let object = constructor.object {
      let found = try get(object, keys.prototype, receiver: constructor)
      if let found = found.object { prototype = found }
    }
    return heap.makeObject(prototype: prototype)
  }
}
