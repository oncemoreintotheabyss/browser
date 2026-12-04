import JSBytecode
import JSHeap

/// `super(...)`, `super.name`, and the end of a derived constructor.
extension JSRuntime {
  /// SuperCall: Construct the constructor's [[Prototype]] with the frame's
  /// `new.target`, bind `this` to the result, and initialize the fields.
  ///
  /// ECMA-262 section 13.3.7.1: <https://tc39.es/ecma262/#sec-super-keyword-runtime-semantics-evaluation>
  mutating func superCall(_ arguments: [JSValue], _ state: ExecutionState) throws(JSThrow)
    -> JSValue
  {
    let activeFunction = value(.callee, state)
    guard let function = activeFunction.object,
      let superConstructor = heap.getPrototypeOf(function),
      heap.isConstructor(.object(superConstructor))
    else {
      throw makeError(.typeError, "Super constructor is not a constructor")
    }
    let newTarget = frames[frames.count - 1].newTarget
    let result = try constructFunction(
      .object(superConstructor), arguments: arguments, newTarget: newTarget)
    if !value(.this, state).isEmpty {
      throw makeError(.referenceError, "Super constructor may only be called once")
    }
    set(.this, state, result)
    try initializeFields(of: activeFunction, on: result)
    return result
  }

  /// The object `super` refers to: the [[Prototype]] of the running
  /// method's [[HomeObject]] (GetSuperBase), with `this` checked.
  private mutating func superBase(_ state: ExecutionState) throws(JSThrow) -> (JSObject, JSValue) {
    let this = value(.this, state)
    if this.isEmpty {
      throw makeError(.referenceError, "Must call super constructor before using 'super'")
    }
    guard case .function(let slots) = heap.callableSlots(of: value(.callee, state)),
      let home = slots.homeObject.object, let base = heap.getPrototypeOf(home)
    else {
      throw makeError(.typeError, "Cannot use 'super' here")
    }
    return (base, this)
  }

  mutating func getSuperProperty(_ keyValue: JSValue, _ state: ExecutionState) throws(JSThrow)
    -> JSValue
  {
    let (base, this) = try superBase(state)
    return try get(base, try toPropertyKey(keyValue), receiver: this)
  }

  /// PutValue of a super reference, which is strict mode code.
  mutating func setSuperProperty(_ keyValue: JSValue, _ value: JSValue, _ state: ExecutionState)
    throws(JSThrow)
  {
    let (base, this) = try superBase(state)
    let key = try toPropertyKey(keyValue)
    let result: SetResult
    do {
      result = try heap.set(base, key, value, receiver: this)
    } catch {
      throw objectOperationError(error)
    }
    switch result {
    case .completed(true): return
    case .completed(false): throw makeError(.typeError, "Cannot assign to a super property")
    case .callSetter(let setter, let receiver):
      _ = try callFunction(setter, this: receiver, arguments: [value])
    }
  }

  /// The result of [[Construct]] for a derived constructor: an object it
  /// returned, else `this`, which `super()` must have bound (10.2.2 steps
  /// 10 to 12).
  mutating func derivedConstructorResult(_ result: JSValue, this: JSValue) throws(JSThrow)
    -> JSValue
  {
    if result.isObject { return result }
    if !result.isUndefined {
      throw makeError(.typeError, "Derived constructors may only return an object or undefined")
    }
    if this.isEmpty {
      throw makeError(.referenceError, "Must call super constructor in a derived class")
    }
    return this
  }
}
