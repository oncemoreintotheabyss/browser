import JSHeap
import JSNumerics

/// The type conversions of ECMA-262 section 7.1 that may run user code, so
/// that live here rather than in the heap.
extension JSRuntime {
  /// ToBoolean ( argument ). An object with [[IsHTMLDDA]] is false
  /// (B.3.6.1).
  ///
  /// ECMA-262 section 7.1.2: <https://tc39.es/ecma262/#sec-toboolean>
  @inline(__always)
  func toBoolean(_ value: JSValue) -> Bool {
    if let boolean = value.boolean { return boolean }
    if let number = value.number { return !(number == 0 || number.isNaN) }
    if value.isNullish { return false }
    if let string = value.string { return heap.length(of: string) != 0 }
    if let bigInt = value.bigInt { return !heap.value(of: bigInt).isZero }
    return !heap.isHTMLDDA(value)
  }

  enum PreferredType {
    case string
    case number
  }

  /// ToPrimitive ( input, preferredType ): @@toPrimitive if the object has
  /// one, else OrdinaryToPrimitive.
  ///
  /// ECMA-262 section 7.1.1: <https://tc39.es/ecma262/#sec-toprimitive>
  mutating func toPrimitive(_ value: JSValue, preferring hint: PreferredType? = nil) throws(JSThrow)
    -> JSValue
  {
    guard let object = value.object else { return value }
    let exotic = try get(object, .symbol(symbols.toPrimitive), receiver: value)
    if !exotic.isNullish {
      let hintName = hint.map { $0 == .string ? "string" : "number" } ?? "default"
      let result = try callFunction(
        exotic, this: value, arguments: [.string(heap.makeString(hintName))])
      if result.isObject { throw makeError(.typeError, "Cannot convert object to primitive value") }
      return result
    }
    return try ordinaryToPrimitive(object, preferring: hint ?? .number)
  }

  /// OrdinaryToPrimitive ( O, hint ): `valueOf` then `toString`, or the
  /// other way round for a string hint.
  ///
  /// ECMA-262 section 7.1.1.1: <https://tc39.es/ecma262/#sec-ordinarytoprimitive>
  mutating func ordinaryToPrimitive(_ object: JSObject, preferring hint: PreferredType)
    throws(JSThrow) -> JSValue
  {
    let value = JSValue.object(object)
    let order = hint == .string ? [keys.toString, keys.valueOf] : [keys.valueOf, keys.toString]
    for key in order {
      let method = try get(object, key, receiver: value)
      guard heap.isCallable(method) else { continue }
      let result = try callFunction(method, this: value, arguments: [])
      if !result.isObject { return result }
    }
    throw makeError(.typeError, "Cannot convert object to primitive value")
  }

  /// ToNumber ( argument ): a TypeError for a BigInt.
  ///
  /// ECMA-262 section 7.1.4: <https://tc39.es/ecma262/#sec-tonumber>
  @inline(__always)
  mutating func toNumber(_ value: JSValue) throws(JSThrow) -> Double {
    if let number = value.number { return number }
    return try toNumberSlowly(value)
  }

  private mutating func toNumberSlowly(_ value: JSValue) throws(JSThrow) -> Double {
    let primitive = try toPrimitive(value, preferring: .number)
    do {
      return try heap.toNumber(primitive)
    } catch {
      throw objectOperationError(error)
    }
  }

  /// ToString ( argument ).
  ///
  /// ECMA-262 section 7.1.17: <https://tc39.es/ecma262/#sec-tostring>
  mutating func toString(_ value: JSValue) throws(JSThrow) -> JSString {
    if let string = value.string { return string }
    if let number = value.number { return heap.makeString(numberToString(number)) }
    if value.isUndefined { return heap.makeString("undefined") }
    if value.isNull { return heap.makeString("null") }
    if let boolean = value.boolean { return heap.makeString(boolean ? "true" : "false") }
    if value.isSymbol { throw makeError(.typeError, "Cannot convert a Symbol value to a string") }
    if let bigInt = value.bigInt { return heap.makeString(bigIntToString(heap.value(of: bigInt))) }
    return try toString(toPrimitive(value, preferring: .string))
  }

  /// ToPropertyKey ( argument ), with a fast path for integer indices.
  ///
  /// ECMA-262 section 7.1.19: <https://tc39.es/ecma262/#sec-topropertykey>
  mutating func toPropertyKey(_ value: JSValue) throws(JSThrow) -> PropertyKey {
    if let number = value.number, number >= 0, number <= Double(PropertyKey.largestArrayIndex),
      number == number.rounded(.towardZero), !(number == 0 && number.sign == .minus)
    {
      return .index(UInt32(number))
    }
    if let symbol = value.symbol { return .symbol(symbol) }
    if let string = value.string { return heap.propertyKey(string) }
    let primitive = try toPrimitive(value, preferring: .string)
    if let symbol = primitive.symbol { return .symbol(symbol) }
    return heap.propertyKey(try toString(primitive))
  }

  /// A property key as a value: its symbol or a string.
  mutating func keyValue(_ key: PropertyKey) -> JSValue {
    heap.value(of: key)
  }

  /// ToObject ( argument ): primitives get a wrapper object of their type,
  /// with the primitive in its internal slot.
  ///
  /// ECMA-262 section 7.1.18: <https://tc39.es/ecma262/#sec-toobject>
  mutating func toObject(_ value: JSValue) throws(JSThrow) -> JSObject {
    if let object = value.object { return object }
    if value.isNullish {
      throw makeError(.typeError, "Cannot convert \(value.isNull ? "null" : "undefined") to object")
    }
    let realm = currentRealm
    if let string = value.string {
      return makeStringObject(string, prototype: realm.stringPrototype)
    }
    let kind: InternalSlotKind =
      value.isNumber
      ? .numberData : value.isBoolean ? .booleanData : value.isBigInt ? .bigIntData : .symbolData
    return makeObject(prototype: primitivePrototype(of: value, realm), slots: kind, values: [value])
  }

  /// The prototype a primitive's properties are looked up on.
  func primitivePrototype(of value: JSValue, _ realm: Realm) -> JSObject {
    if value.isString { return realm.stringPrototype }
    if value.isNumber { return realm.numberPrototype }
    if value.isBoolean { return realm.booleanPrototype }
    if value.isSymbol { return realm.symbolPrototype }
    if value.isBigInt { return realm[.bigIntPrototype] }
    return realm.objectPrototype
  }

  /// The result of `typeof`, as a string.
  mutating func typeOfString(_ value: JSValue) -> JSString {
    heap.makeString(heap.typeOf(value).rawValue)
  }

  /// The realm of the running code, or the main realm outside any code.
  var currentRealm: Realm {
    realms[currentRealmIndex]
  }

  /// The number of the running code's realm, or the main realm's: a running
  /// built-in's own realm when no frame was pushed since it was called.
  var currentRealmIndex: Int {
    if let builtin = builtinCalls.last, builtin.frameCount == frames.count {
      return Int(builtin.realm)
    }
    guard let frame = frames.last else { return 0 }
    return Int(codes[frame.codeID].realm)
  }
}
