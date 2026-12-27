import JSBytecode
import JSHeap

/// `super(...)`, `super.name`, and the end of a derived constructor.
extension JSRuntime {
  /// GetSuperConstructor: the active function's [[Prototype]], an object or
  /// null. In an arrow function or eval code, the active function is the
  /// constructor in the this cell it shares.
  ///
  /// ECMA-262 section 13.3.7.2: <https://tc39.es/ecma262/#sec-getsuperconstructor>
  func superConstructor(_ state: ExecutionState) -> JSValue {
    guard let function = activeFunction(state).object,
      let prototype = heap.getPrototypeOf(function)
    else { return .null }
    return .object(prototype)
  }

  /// The function whose `super` a SuperCall calls: the running
  /// constructor, or the one whose this cell the frame shares.
  private func activeFunction(_ state: ExecutionState) -> JSValue {
    let cell = thisCell(of: frames[frames.count - 1])
    return cell.map { heap.environmentSlot(Self.thisCellConstructorSlot, of: $0) }
      ?? value(.callee, state)
  }

  /// SuperCall, once GetSuperConstructor has given `superConstructor` and
  /// the arguments are evaluated: Construct it with the frame's
  /// `new.target`, bind `this` to the result, and initialize the fields.
  /// In an arrow function or eval code, the constructor and its `this` are
  /// in the this cell it shares.
  ///
  /// ECMA-262 section 13.3.7.1: <https://tc39.es/ecma262/#sec-super-keyword-runtime-semantics-evaluation>
  mutating func superCall(
    _ superConstructor: JSValue,
    _ arguments: [JSValue],
    _ state: ExecutionState
  ) throws(JSThrow) -> JSValue {
    guard heap.isConstructor(superConstructor) else {
      throw makeError(.typeError, "Super constructor is not a constructor")
    }
    let cell = thisCell(of: frames[frames.count - 1])
    let activeFunction = activeFunction(state)
    let newTarget = frames[frames.count - 1].newTarget
    let result = try constructFunction(
      superConstructor, arguments: arguments, newTarget: newTarget)
    let boundThis = cell.map { thisValue(in: $0) } ?? value(.this, state)
    if !boundThis.isEmpty {
      throw makeError(.referenceError, "Super constructor may only be called once")
    }
    if let cell { bindThis(result, in: cell) }
    set(.this, state, result)
    try initializeFields(of: activeFunction, on: result)
    return result
  }

  /// GetSuperBase: the [[Prototype]] of the running method's
  /// [[HomeObject]], an object or null.
  ///
  /// ECMA-262 section 9.1.1.3.5: <https://tc39.es/ecma262/#sec-getsuperbase>
  mutating func superBase(_ state: ExecutionState) throws(JSThrow) -> JSValue {
    guard case .function(let slots) = heap.callableSlots(of: value(.callee, state)),
      let home = slots.homeObject.object
    else {
      throw makeError(.typeError, "Cannot use 'super' here")
    }
    return heap.getPrototypeOf(home).map { .object($0) } ?? .null
  }

  /// The receiver of a super reference: `this`, which `super()` must have
  /// bound.
  private mutating func superThis(_ state: ExecutionState) throws(JSThrow) -> JSValue {
    let this = value(.this, state)
    if this.isEmpty {
      throw makeError(.referenceError, "Must call super constructor before using 'super'")
    }
    return this
  }

  /// GetValue of a super reference: ToObject of the base, ToPropertyKey of
  /// the key, then [[Get]] with `this` as the receiver.
  mutating func getSuperProperty(_ base: JSValue, _ keyValue: JSValue, _ state: ExecutionState)
    throws(JSThrow) -> JSValue
  {
    guard let object = base.object else {
      throw makeError(.typeError, "Cannot read properties of null")
    }
    return try get(object, try toPropertyKey(keyValue), receiver: superThis(state))
  }

  /// PutValue of a super reference: a TypeError in strict mode code when
  /// [[Set]] fails.
  mutating func setSuperProperty(
    _ base: JSValue,
    _ keyValue: JSValue,
    _ value: JSValue,
    _ state: ExecutionState
  ) throws(JSThrow) {
    guard let object = base.object else { throw cannotSet(base, keyValue) }
    let key = try toPropertyKey(keyValue)
    if try !set(object, key, value, receiver: superThis(state)), isStrict(state) {
      throw makeError(.typeError, "Cannot assign to a super property")
    }
  }

  /// The result of [[Construct]] for a derived constructor: an object it
  /// returned, else `this`, which `super()` must have bound (10.2.2 steps
  /// 11 to 14). The caller's context is running again by then, so the
  /// errors are the caller's realm's.
  mutating func derivedConstructorResult(_ result: JSValue, this: JSValue) throws(JSThrow)
    -> JSValue
  {
    if result.isObject { return result }
    if !result.isUndefined {
      let message = "Derived constructors may only return an object or undefined"
      throw JSThrow(.object(makeErrorObject(.typeError, message, realm: callerRealm)))
    }
    if this.isEmpty {
      let message = "Must call super constructor in a derived class"
      throw JSThrow(.object(makeErrorObject(.referenceError, message, realm: callerRealm)))
    }
    return this
  }

  /// The realm of the code that called the running frame: the realm that
  /// is current once the frame is removed.
  var callerRealm: Realm {
    let callerFrameCount = frames.count - 1
    if let builtin = builtinCalls.last, builtin.frameCount == callerFrameCount {
      return realms[Int(builtin.realm)]
    }
    guard callerFrameCount > 0 else { return realms[0] }
    return realms[Int(codes[frames[callerFrameCount - 1].codeID].realm)]
  }
}
