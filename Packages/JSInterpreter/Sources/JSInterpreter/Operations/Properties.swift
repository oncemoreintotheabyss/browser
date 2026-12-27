import JSBytecode
import JSHeap

/// Property access: GetValue and PutValue for property references, with an
/// inline cache at each `getProperty` and `setProperty`.
extension JSRuntime {
  /// [[Get]], calling a getter if the heap hands one back.
  mutating func get(_ object: JSObject, _ key: PropertyKey, receiver: JSValue) throws(JSThrow)
    -> JSValue
  {
    switch heap.get(object, key, receiver: receiver) {
    case .value(let value): return value
    case .callGetter(let getter, let receiver):
      return try callFunction(getter, this: receiver, arguments: [])
    case .proxy(let proxy): return try proxyGet(proxy, key, receiver: receiver)
    }
  }

  /// GetValue for a property of any value: GetV, which looks a primitive's
  /// property up on its prototype with the primitive as the receiver.
  ///
  /// ECMA-262 section 7.3.3: <https://tc39.es/ecma262/#sec-getv>
  mutating func getValue(_ base: JSValue, _ key: PropertyKey) throws(JSThrow) -> JSValue {
    if let object = base.object { return try get(object, key, receiver: base) }
    if let string = base.string {
      if key == keys.length { return .number(Double(heap.length(of: string))) }
      if let index = key.arrayIndex, Int(index) < heap.length(of: string) {
        return .string(heap.makeString([heap.codeUnits(of: string)[Int(index)]]))
      }
    }
    if base.isNullish {
      let name = heap.repairedSwiftString(of: try toString(keyValue(key)))
      throw makeError(
        .typeError,
        "Cannot read properties of \(base.isNull ? "null" : "undefined") (reading '\(name)')")
    }
    return try get(primitivePrototype(of: base, currentRealm), key, receiver: base)
  }

  /// `object.name`, through the instruction's inline cache: an own data
  /// property, one found on a prototype (`array.push`, a class's method),
  /// a getter found on a prototype (`map.size`, a DOM attribute), or for a
  /// string, one of String.prototype's data properties (`string.slice`).
  @inline(__always)
  mutating func getProperty(_ base: JSValue, _ name: NameIndex, _ state: ExecutionState)
    throws(JSThrow) -> JSValue
  {
    let cache = state.cacheBase + state.next - 1
    if let cached = caches[cache]?.property {
      if let object = base.object {
        if let value = heap.cachedValue(of: object, cached) { return value }
        if cached.isAccessor, let getter = heap.cachedGetter(of: object, cached) {
          return try callCachedGetter(getter, this: base)
        }
      } else if base.isString, key(name, state) != keys.length,
        let value = heap.cachedValue(of: realms[state.realm].stringPrototype, cached)
      {
        return value
      }
    }
    let key = key(name, state)
    if let object = base.object {
      let found =
        heap.cacheableProperty(object, key) ?? heap.cacheableInheritedProperty(object, key)
        ?? heap.cacheableInheritedAccessor(object, key)
      caches[cache] = found.map(InlineCache.property)
    } else if base.isString, key != keys.length {
      // A string's own properties are its length and indices; any other
      // name is String.prototype's or inherited by it.
      let prototype = realms[state.realm].stringPrototype
      let found =
        heap.cacheableProperty(prototype, key) ?? heap.cacheableInheritedProperty(prototype, key)
      caches[cache] = found.map(InlineCache.property)
    }
    return try getValue(base, key)
  }

  /// Calls the getter a cached accessor handed back, as [[Get]] would: an
  /// accessor without one gives undefined. Kept out of line, so a data
  /// property's hit stays small where `getProperty` is inlined.
  @inline(never)
  mutating func callCachedGetter(_ getter: JSValue, this receiver: JSValue) throws(JSThrow)
    -> JSValue
  {
    if getter.isUndefined { return .undefined }
    return try callFunction(getter, this: receiver, arguments: [])
  }

  @inline(__always)
  mutating func getIndexed(_ base: JSValue, _ keyValue: JSValue) throws(JSThrow) -> JSValue {
    if let object = base.object, let index = keyValue.number, index >= 0,
      index < Double(PropertyKey.largestArrayIndex), index == index.rounded(.towardZero),
      case .value(let element) = heap.get(object, .index(UInt32(index)))
    {
      return element
    }
    // GetValue makes the base an object before it converts the key.
    if base.isNullish {
      throw makeError(
        .typeError, "Cannot read properties of \(base.isNull ? "null" : "undefined")")
    }
    return try getValue(base, toPropertyKey(keyValue))
  }

  /// The key of a property reference read and then written (`a[k] += 1`),
  /// converted once: GetValue makes the base an object, which throws for
  /// undefined and null, before it converts the key.
  mutating func referenceKey(_ key: JSValue, base: JSValue) throws(JSThrow) -> JSValue {
    if base.isNullish {
      throw makeError(
        .typeError, "Cannot read properties of \(base.isNull ? "null" : "undefined")")
    }
    return keyValue(try toPropertyKey(key))
  }

  /// `object.name = value`, through the instruction's inline cache: an own
  /// writable data property, or at a site that adds the property
  /// (`this.x = x` in a constructor), what adding it did.
  @inline(__always)
  mutating func setProperty(
    _ base: JSValue,
    _ name: NameIndex,
    _ value: JSValue,
    _ state: ExecutionState
  ) throws(JSThrow) {
    let cache = state.cacheBase + state.next - 1
    if let object = base.object, let cached = caches[cache] {
      switch cached {
      case .property(let property):
        if property.isWritable, heap.setCachedValue(value, of: object, property) { return }
      case .addition(let addition):
        if heap.addCachedProperty(value, to: object, addition) { return }
      }
    }
    try setPropertyUncached(base, name, value, cache: cache, state)
  }

  /// PutValue for `object.name = value` on a cache miss, then the entry for
  /// the next write: what adding the property did, if this write added it
  /// with nothing on the prototype chain in the way, or else where the
  /// object keeps it.
  private mutating func setPropertyUncached(
    _ base: JSValue,
    _ name: NameIndex,
    _ value: JSValue,
    cache: Int,
    _ state: ExecutionState
  ) throws(JSThrow) {
    let key = key(name, state)
    let addition = base.object.flatMap { heap.cacheableAddition($0, key) }
    try putValue(base, key, value, isStrict: isStrict(state))
    if let addition {
      caches[cache] = .addition(addition)
    } else if let object = base.object, let cached = heap.cacheableProperty(object, key),
      cached.isWritable
    {
      caches[cache] = .property(cached)
    }
  }

  mutating func setIndexed(
    _ base: JSValue,
    _ keyValue: JSValue,
    _ value: JSValue,
    _ state: ExecutionState
  ) throws(JSThrow) {
    if base.isNullish { throw cannotSet(base, keyValue) }
    try putValue(base, toPropertyKey(keyValue), value, isStrict: isStrict(state))
  }

  /// PutValue for a property reference: [[Set]] on the object (ToObject's
  /// prototype for a primitive), calling a setter the heap hands back, and a
  /// TypeError in strict mode code when [[Set]] fails.
  ///
  /// ECMA-262 section 6.2.5.6: <https://tc39.es/ecma262/#sec-putvalue>
  mutating func putValue(_ base: JSValue, _ key: PropertyKey, _ value: JSValue, isStrict: Bool)
    throws(JSThrow)
  {
    if base.isNullish { throw cannotSet(base, keyValue(key)) }
    let object = base.object ?? primitivePrototype(of: base, currentRealm)
    if try set(object, key, value, receiver: base) { return }
    if isStrict {
      let name = heap.repairedSwiftString(of: try toString(keyValue(key)))
      throw makeError(.typeError, "Cannot assign to read only property '\(name)'")
    }
  }

  /// The conversions ArraySetLength makes of an object it is given as a
  /// new length, which the heap leaves to the interpreter: ToUint32, then
  /// ToNumber, each running ToPrimitive. The heap then checks the Number.
  ///
  /// ECMA-262 section 10.4.2.4: <https://tc39.es/ecma262/#sec-arraysetlength>
  mutating func arrayLengthNumber(_ value: JSValue) throws(JSThrow) -> Double {
    _ = try toNumber(value)
    return try toNumber(value)
  }

  /// Whether the running instruction is strict mode code: all of strict
  /// code, or a class in sloppy code.
  func isStrict(_ state: ExecutionState) -> Bool {
    state.isStrict || state.code.strictRanges.contains { $0.contains(state.next - 1) }
  }

  mutating func cannotSet(_ base: JSValue, _ key: JSValue) -> JSThrow {
    let name = key.string.map { " (setting '\(heap.repairedSwiftString(of: $0))')" } ?? ""
    return makeError(
      .typeError, "Cannot set properties of \(base.isNull ? "null" : "undefined")\(name)")
  }

  /// `delete object[key]` (13.5.1.2): a TypeError in strict mode code when
  /// [[Delete]] refuses.
  mutating func deleteProperty(_ base: JSValue, _ key: PropertyKey, _ state: ExecutionState)
    throws(JSThrow) -> Bool
  {
    let object = try toObject(base)
    let deleted = try delete(object, key)
    if !deleted, isStrict(state) {
      let name = heap.repairedSwiftString(of: try toString(keyValue(key)))
      throw makeError(.typeError, "Cannot delete property '\(name)'")
    }
    return deleted
  }

  /// `key in object` (13.10.1).
  mutating func hasPropertyOperator(_ key: JSValue, _ object: JSValue) throws(JSThrow) -> Bool {
    guard let target = object.object else {
      throw makeError(.typeError, "Cannot use 'in' operator to search for a key in a primitive")
    }
    return try hasProperty(target, toPropertyKey(key))
  }

  /// InstanceofOperator ( V, target ).
  ///
  /// ECMA-262 section 13.10.2: <https://tc39.es/ecma262/#sec-instanceofoperator>
  mutating func instanceOf(_ value: JSValue, _ target: JSValue) throws(JSThrow) -> Bool {
    guard let targetObject = target.object else {
      throw makeError(.typeError, "Right-hand side of 'instanceof' is not an object")
    }
    let handler = try get(targetObject, .symbol(symbols.hasInstance), receiver: target)
    if !handler.isNullish {
      return toBoolean(try callFunction(handler, this: target, arguments: [value]))
    }
    guard heap.isCallable(target) else {
      throw makeError(.typeError, "Right-hand side of 'instanceof' is not callable")
    }
    return try ordinaryHasInstance(target, value)
  }

  /// OrdinaryHasInstance ( C, O ).
  ///
  /// ECMA-262 section 7.3.21: <https://tc39.es/ecma262/#sec-ordinaryhasinstance>
  mutating func ordinaryHasInstance(_ constructor: JSValue, _ value: JSValue) throws(JSThrow)
    -> Bool
  {
    guard heap.isCallable(constructor), let constructorObject = constructor.object else {
      return false
    }
    if case .bound(let bound) = heap.callableSlots(of: constructor) {
      return try instanceOf(value, .object(bound.target))
    }
    guard var current = value.object else { return false }
    let prototype = try get(constructorObject, keys.prototype, receiver: constructor)
    guard let prototypeObject = prototype.object else {
      throw makeError(.typeError, "Function has non-object prototype in instanceof check")
    }
    while let next = try getPrototypeOf(current) {
      if next == prototypeObject { return true }
      current = next
    }
    return false
  }
}
