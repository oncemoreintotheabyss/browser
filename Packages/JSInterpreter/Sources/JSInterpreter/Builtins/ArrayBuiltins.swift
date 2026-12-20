import JSHeap
import JSNumerics

/// The Array constructor and its properties (ECMA-262 sections 23.1.1 and
/// 23.1.2), and the operations Array.prototype's methods share.
extension JSRuntime {
  mutating func installArrayBuiltins(_ context: inout RealmContext) {
    let prototype = context.realm.arrayPrototype
    let array = defineConstructor("Array", 1, prototype: prototype, context, Self.arrayConstructor)
    context.realm.intrinsics[.arrayConstructor] = array
    defineMethod(array, "from", 1, context, Self.arrayFrom)
    defineMethod(array, "fromAsync", 1, context, Self.arrayFromAsync)
    defineMethod(array, "isArray", 1, context, Self.arrayIsArray)
    defineMethod(array, "of", 0, context, Self.arrayOf)
    defineGetter(
      array, key: .symbol(symbols.species), name: "[Symbol.species]", context, Self.returnThis)
    installArrayAccess(prototype, context)
    installArrayCallbacks(prototype, context)
    installArrayMutations(prototype, context)
    installArrayCopies(prototype, context)
    installArrayIterators(&context)
    installArrayUnscopables(prototype)
  }

  /// Array ( ...values ).
  ///
  /// ECMA-262 section 23.1.1.1: <https://tc39.es/ecma262/#sec-array>
  static func arrayConstructor(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let newTarget = call.newTarget.isUndefined ? call.callee : call.newTarget
    let prototype = try runtime.prototype(from: newTarget) { $0.arrayPrototype }
    let arguments = runtime.arguments(call)
    guard arguments.count == 1 else {
      return .object(try runtime.makeArray(arguments, prototype: prototype))
    }
    guard let length = arguments[0].number else {
      return .object(try runtime.makeArray(arguments, prototype: prototype))
    }
    guard Double(toUInt32(length)) == length else {
      throw runtime.makeError(.rangeError, "Invalid array length")
    }
    return .object(try runtime.arrayCreate(Int(length), prototype: prototype))
  }

  /// ArrayCreate ( length [ , proto ] ).
  ///
  /// ECMA-262 section 10.4.2.2: <https://tc39.es/ecma262/#sec-arraycreate>
  mutating func arrayCreate(_ length: Int, prototype: JSObject? = nil) throws(JSThrow) -> JSObject {
    do {
      return try heap.makeArray(
        length: UInt64(max(length, 0)), prototype: prototype ?? currentRealm.arrayPrototype)
    } catch {
      throw makeError(.rangeError, "Invalid array length")
    }
  }

  /// Array.isArray ( arg ).
  static func arrayIsArray(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue
  {
    .boolean(try runtime.isArray(runtime.argument(call, 0)))
  }

  /// Array.of ( ...items ).
  ///
  /// ECMA-262 section 23.1.2.3: <https://tc39.es/ecma262/#sec-array.of>
  static func arrayOf(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue {
    let items = runtime.arguments(call)
    let scope = runtime.heap.openRootScope()
    defer { runtime.heap.closeRootScope(scope) }
    let array = try runtime.constructOrArray(call.this, length: items.count)
    _ = runtime.heap.root(.object(array))
    for (index, item) in items.enumerated() {
      try runtime.createDataPropertyOrThrow(array, runtime.indexKey(index), item)
    }
    try runtime.setOrThrow(array, runtime.keys.length, .number(Double(items.count)))
    return .object(array)
  }

  /// `Construct(C, « len »)` when `this` is a constructor, else
  /// ArrayCreate: how Array.from and Array.of make their result.
  mutating func constructOrArray(_ constructor: JSValue, length: Int?) throws(JSThrow) -> JSObject {
    guard heap.isConstructor(constructor) else { return try arrayCreate(length ?? 0) }
    let arguments = length.map { [JSValue.number(Double($0))] } ?? []
    let result = try constructFunction(constructor, arguments: arguments)
    guard let object = result.object else {
      throw makeError(.typeError, "The constructor did not return an object")
    }
    return object
  }

  /// ArraySpeciesCreate ( originalArray, length ).
  ///
  /// ECMA-262 section 10.4.2.3: <https://tc39.es/ecma262/#sec-arrayspeciescreate>
  mutating func arraySpeciesCreate(_ original: JSObject, length: Int) throws(JSThrow) -> JSObject {
    guard try isArray(.object(original)) else { return try arrayCreate(length) }
    var constructor = try get(original, keys.constructor, receiver: .object(original))
    if let object = constructor.object, heap.isConstructor(constructor),
      try isOtherRealmArrayConstructor(object)
    {
      constructor = .undefined
    }
    if let object = constructor.object {
      constructor = try get(object, .symbol(symbols.species), receiver: constructor)
      if constructor.isNull { constructor = .undefined }
    }
    if constructor.isUndefined { return try arrayCreate(length) }
    guard heap.isConstructor(constructor) else {
      throw makeError(.typeError, "The species is not a constructor")
    }
    return try constructOrArray(constructor, length: length)
  }

  /// Whether `object` is %Array% of a realm other than the running one,
  /// which ArraySpeciesCreate replaces with the running realm's.
  private mutating func isOtherRealmArrayConstructor(_ object: JSObject) throws(JSThrow) -> Bool {
    let realm = try functionRealm(of: object)
    return realm != currentRealmIndex && realms[realm][.arrayConstructor] == object
  }

  /// LengthOfArrayLike ( obj ).
  ///
  /// ECMA-262 section 7.3.19: <https://tc39.es/ecma262/#sec-lengthofarraylike>
  mutating func lengthOfArrayLike(_ object: JSObject) throws(JSThrow) -> Int {
    if heap.isArray(object) { return Int(heap.length(ofArray: object)) }
    return toLength(try toNumber(get(object, keys.length, receiver: .object(object))))
  }

  /// Get ( O, ! ToString(𝔽(index)) ).
  mutating func element(_ object: JSObject, _ index: Int) throws(JSThrow) -> JSValue {
    try get(object, indexKey(index), receiver: .object(object))
  }

  /// HasProperty ( O, ! ToString(𝔽(index)) ).
  mutating func hasElement(_ object: JSObject, _ index: Int) throws(JSThrow) -> Bool {
    try hasProperty(object, indexKey(index))
  }

  /// The relative index arguments of `slice`, `fill`, `copyWithin`, and
  /// the rest: ToIntegerOrInfinity, counted from the end when negative,
  /// clamped to 0...length. `undefined` is `fallback`.
  mutating func relativeIndex(_ value: JSValue, length: Int, undefined fallback: Int)
    throws(JSThrow) -> Int
  {
    if value.isUndefined { return fallback }
    return toClampedIndex(try toNumber(value), length: length)
  }

  /// The largest length an array-like may reach: 2^53 - 1.
  static let maximumSafeLength = 9_007_199_254_740_991
}
