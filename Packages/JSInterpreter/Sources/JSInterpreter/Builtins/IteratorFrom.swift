import JSHeap

/// Iterator.from and %WrapForValidIteratorPrototype% (ECMA-262 sections
/// 27.1.3.2.1 and 27.1.3.2.1.1).
extension JSRuntime {
  mutating func installIteratorFrom(_ iterator: JSObject, _ context: inout RealmContext) {
    defineMethod(iterator, "from", 1, context, Self.iteratorFrom)
    let wrapper = heap.makeObject(prototype: context.realm.iteratorPrototype)
    _ = heap.makePersistentRoot(.object(wrapper))
    context.realm.intrinsics[.wrapForValidIteratorPrototype] = wrapper
    defineMethod(wrapper, "next", 0, context, Self.wrappedIteratorNext)
    defineMethod(wrapper, "return", 0, context, Self.wrappedIteratorReturn)
  }

  /// Iterator.from ( O ): the iterator itself when it already inherits from
  /// %Iterator.prototype%, else a wrapper that forwards to it.
  ///
  /// ECMA-262 section 27.1.3.2.1: <https://tc39.es/ecma262/#sec-iterator.from>
  static func iteratorFrom(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue
  {
    let (iterator, next) = try runtime.iteratorFlattenable(
      runtime.argument(call, 0), iteratingStrings: true)
    let realm = runtime.currentRealm
    if try runtime.inherits(iterator, from: realm.iteratorPrototype) { return iterator }
    let wrapper = runtime.makeObject(
      prototype: realm[.wrapForValidIteratorPrototype], slots: .wrapForValidIterator,
      values: [iterator, next])
    return .object(wrapper)
  }

  /// %WrapForValidIteratorPrototype%.next ( ).
  ///
  /// ECMA-262 section 27.1.3.2.1.1.1: <https://tc39.es/ecma262/#sec-%wrapforvaliditeratorprototype%.next>
  static func wrappedIteratorNext(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let (iterator, next) = try runtime.wrappedIterator(call, "next")
    return try runtime.callFunction(next, this: iterator, arguments: [])
  }

  /// %WrapForValidIteratorPrototype%.return ( ).
  ///
  /// ECMA-262 section 27.1.3.2.1.1.2: <https://tc39.es/ecma262/#sec-%wrapforvaliditeratorprototype%.return>
  static func wrappedIteratorReturn(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let (iterator, _) = try runtime.wrappedIterator(call, "return")
    let method = try runtime.getMethod(iterator, runtime.keys.returnKey)
    if method.isUndefined { return .object(runtime.iteratorResult(.undefined, done: true)) }
    return try runtime.callFunction(method, this: iterator, arguments: [])
  }

  /// The [[Iterated]] record of `this`, or a TypeError.
  private mutating func wrappedIterator(_ call: HostCall, _ method: String) throws(JSThrow)
    -> (JSValue, JSValue)
  {
    guard let object = call.this.object, hasSlots(call.this, .wrapForValidIterator),
      let slots = heap.internalSlots(of: object)
    else {
      throw makeError(.typeError, "\(method) called on an object that is not a wrapped iterator")
    }
    return (slots.values[0], slots.values[1])
  }

  /// Whether `prototype` is on the prototype chain of `value`.
  mutating func inherits(_ value: JSValue, from prototype: JSObject) throws(JSThrow) -> Bool {
    guard let object = value.object else { return false }
    var current = try getPrototypeOf(object)
    while let object = current {
      if object == prototype { return true }
      current = try getPrototypeOf(object)
    }
    return false
  }
}
