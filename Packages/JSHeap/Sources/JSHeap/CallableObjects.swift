/// Function objects of every kind, and the seam where [[Call]] and
/// [[Construct]] meet the interpreter: `callableSlots(of:)` says what a call
/// would run, and the interpreter runs it.
extension JSHeap {
  /// A new ECMAScript function object (OrdinaryFunctionCreate, without the
  /// `length` and `name` properties, which the caller defines).
  ///
  /// ECMA-262 section 10.2.3: <https://tc39.es/ecma262/#sec-ordinaryfunctioncreate>
  public mutating func makeFunction(_ slots: FunctionSlots, prototype: JSObject?) -> JSObject {
    makeCallable(.function, .function(slots), prototype: prototype)
  }

  /// A new bound function exotic object (BoundFunctionCreate). Its prototype
  /// is the target's [[GetPrototypeOf]], which the caller passes.
  ///
  /// ECMA-262 section 10.4.1.3: <https://tc39.es/ecma262/#sec-boundfunctioncreate>
  public mutating func makeBoundFunction(_ slots: BoundFunctionSlots, prototype: JSObject?)
    -> JSObject
  {
    makeCallable(.boundFunction, .bound(slots), prototype: prototype)
  }

  /// A new built-in function object (CreateBuiltinFunction, without `length`
  /// and `name`).
  ///
  /// ECMA-262 section 10.3.4: <https://tc39.es/ecma262/#sec-createbuiltinfunction>
  public mutating func makeHostFunction(_ slots: HostFunctionSlots, prototype: JSObject?)
    -> JSObject
  {
    makeCallable(.hostFunction, .host(slots), prototype: prototype)
  }

  /// The internal slots of a function object, or nil if the value is not
  /// callable.
  public func callableSlots(of value: JSValue) -> CallableSlots? {
    guard let object = value.object else { return nil }
    let callable = objects[object.index].callable
    return callable == SideTable<CallableSlots>.none ? nil : callables[callable]
  }

  /// Replaces the slots of an ECMAScript function object, which must have
  /// been made by `makeFunction`: MakeMethod sets [[HomeObject]], and
  /// MakeConstructor and MakeClassConstructor change the flags.
  public mutating func setFunctionSlots(_ slots: FunctionSlots, of function: JSObject) {
    precondition(objects[function.index].kind == .function, "Not an ECMAScript function object")
    writeBarrier(function, storing: slots.environment)
    writeBarrier(function, storing: slots.homeObject)
    callables[objects[function.index].callable] = .function(slots)
  }

  /// IsCallable ( argument ).
  ///
  /// ECMA-262 section 7.2.3: <https://tc39.es/ecma262/#sec-iscallable>
  public func isCallable(_ value: JSValue) -> Bool {
    guard let object = value.object else { return false }
    return objects[object.index].kind.isCallable
  }

  /// IsConstructor ( argument ). A bound function has [[Construct]] if its
  /// target does (10.4.1.3 step 6), followed with a loop.
  ///
  /// ECMA-262 section 7.2.4: <https://tc39.es/ecma262/#sec-isconstructor>
  public func isConstructor(_ value: JSValue) -> Bool {
    var current = value
    while let slots = callableSlots(of: current) {
      switch slots {
      case .function(let function): return function.flags.contains(.constructor)
      case .host(let host): return host.isConstructor
      case .bound(let bound): current = .object(bound.target)
      }
    }
    return false
  }

  private mutating func makeCallable(
    _ kind: ObjectKind,
    _ slots: CallableSlots,
    prototype: JSObject?
  ) -> JSObject {
    let object = makeObject(kind: kind, prototype: prototype)
    writeBarriers(object, storing: slots)
    objects[object.index].callable = callables.insert(slots)
    return object
  }

  /// The write barrier for each value the slots refer to, without building
  /// an array of them.
  private mutating func writeBarriers(_ object: JSObject, storing slots: CallableSlots) {
    switch slots {
    case .function(let function):
      writeBarrier(object, storing: function.environment)
      writeBarrier(object, storing: function.homeObject)
      writeBarrier(object, storing: function.lexicalThis)
      writeBarrier(object, storing: function.lexicalNewTarget)
    case .bound(let bound):
      writeBarrier(object, storing: .object(bound.target))
      writeBarrier(object, storing: bound.boundThis)
      for argument in bound.boundArguments { writeBarrier(object, storing: argument) }
    case .host(let host): writeBarrier(object, storing: host.data)
    }
  }
}
