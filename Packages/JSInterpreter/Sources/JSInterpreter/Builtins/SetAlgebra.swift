import JSHeap
import JSNumerics

/// The Set.prototype methods that combine and compare a Set with another
/// set-like object (ECMA-262 section 24.2.4).
extension JSRuntime {
  mutating func installSetAlgebra(_ prototype: JSObject, _ context: RealmContext) {
    defineMethod(prototype, "difference", 1, context, Self.setDifference)
    defineMethod(prototype, "intersection", 1, context, Self.setIntersection)
    defineMethod(prototype, "isDisjointFrom", 1, context, Self.setIsDisjointFrom)
    defineMethod(prototype, "isSubsetOf", 1, context, Self.setIsSubsetOf)
    defineMethod(prototype, "isSupersetOf", 1, context, Self.setIsSupersetOf)
    defineMethod(prototype, "symmetricDifference", 1, context, Self.setSymmetricDifference)
    defineMethod(prototype, "union", 1, context, Self.setUnion)
  }

  /// A Set Record: the set-like object, its size, and its `has` and `keys`.
  struct SetRecord {
    var set: JSValue
    var size: Double
    var has: JSValue
    var keys: JSValue
  }

  /// GetSetRecord ( obj ), with the record's values rooted in the caller's
  /// scope.
  ///
  /// ECMA-262 section 24.2.1.2: <https://tc39.es/ecma262/#sec-getsetrecord>
  mutating func setRecord(_ value: JSValue) throws(JSThrow) -> SetRecord {
    guard let object = value.object else {
      throw makeError(.typeError, "The argument is not a set-like object")
    }
    let number = try toNumber(get(object, heap.propertyKey("size"), receiver: value))
    if number.isNaN { throw makeError(.typeError, "The set-like object's size is not a number") }
    let size = toIntegerOrInfinity(number)
    if size < 0 { throw makeError(.rangeError, "The set-like object's size is negative") }
    let has = try get(object, heap.propertyKey("has"), receiver: value)
    guard heap.isCallable(has) else { throw makeError(.typeError, "'has' is not a function") }
    _ = heap.root(has)
    let keys = try get(object, heap.propertyKey("keys"), receiver: value)
    guard heap.isCallable(keys) else { throw makeError(.typeError, "'keys' is not a function") }
    _ = heap.root(keys)
    return SetRecord(set: value, size: size, has: has, keys: keys)
  }

  /// The other's Set Record and the Set a result starts from (a copy of
  /// `set`, or empty), rooted for the caller's scope.
  private mutating func setOperands(_ set: JSObject, _ call: HostCall, copy: Bool)
    throws(JSThrow) -> (SetRecord, JSObject)
  {
    let record = try setRecord(argument(call, 0))
    let result = makeSet()
    _ = heap.root(.object(result))
    if copy { copySetData(of: set, into: result) }
    return (record, result)
  }

  /// Makes `result`'s entries a copy of `set`'s, as they are now.
  private mutating func copySetData(of set: JSObject, into result: JSObject) {
    guard let slots = heap.internalSlots(of: set) else { return }
    heap.setInternalSlots(slots, of: result)
  }

  /// Calls `has` of the other set-like object.
  private mutating func otherHas(_ record: SetRecord, _ value: JSValue) throws(JSThrow) -> Bool {
    toBoolean(try callFunction(record.has, this: record.set, arguments: [value]))
  }

  /// Every value of `set`, including ones added while visiting, until
  /// `body` returns false. Returns false if it stopped early.
  @discardableResult
  private mutating func forEachSetValue(
    _ set: JSObject,
    _ body: (inout JSRuntime, JSValue) throws(JSThrow) -> Bool
  ) throws(JSThrow) -> Bool {
    var position = 0
    while let (index, entry) = nextEntry(set, from: position, width: 1) {
      try countStep()
      guard try body(&self, entry[0]) else { return false }
      position = index + 1
    }
    return true
  }

  /// Every value the other set-like object's `keys` iterator produces,
  /// until `body` returns false, which closes the iterator. Returns false
  /// if it stopped early. `opened` runs once the iterator and its `next`
  /// have been read, before the first value.
  @discardableResult
  private mutating func forEachOtherKey(
    _ record: SetRecord,
    opened: (inout JSRuntime) -> Void = { _ in },
    _ body: (inout JSRuntime, JSValue) throws(JSThrow) -> Bool
  ) throws(JSThrow) -> Bool {
    let iterator = try callFunction(record.keys, this: record.set, arguments: [])
    guard iterator.isObject else { throw makeError(.typeError, "keys() did not return an object") }
    _ = heap.root(iterator)
    let next = try getValue(iterator, keys.next)
    _ = heap.root(next)
    opened(&self)
    let current = heap.root(.undefined)
    while true {
      try countStep()
      let result = try callFunction(next, this: iterator, arguments: [])
      guard result.isObject else { throw makeError(.typeError, "Iterator result is not an object") }
      heap[current] = result
      if toBoolean(try getValue(result, keys.done)) { return true }
      let value = canonicalKey(try getValue(result, keys.value))
      heap[current] = value
      guard try body(&self, value) else {
        try closeIterator(iterator)
        return false
      }
    }
  }

  /// IteratorClose ( iteratorRecord, completion ) for a normal completion:
  /// `return`'s errors and a non-object result are thrown.
  mutating func closeIterator(_ iterator: JSValue) throws(JSThrow) {
    let method = try getValue(iterator, keys.returnKey)
    if method.isNullish { return }
    let result = try callFunction(method, this: iterator, arguments: [])
    guard result.isObject else { throw makeError(.typeError, "Iterator result is not an object") }
  }

  /// Set.prototype.union ( other ).
  static func setUnion(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue {
    let scope = runtime.heap.openRootScope()
    defer { runtime.heap.closeRootScope(scope) }
    let set = try runtime.thisCollection(call, .set, "Set.prototype.union")
    let (record, result) = try runtime.setOperands(set, call, copy: false)
    let copy = { (runtime: inout JSRuntime) in runtime.copySetData(of: set, into: result) }
    try runtime.forEachOtherKey(record, opened: copy) { runtime, value in
      if runtime.entryPosition(result, value) == nil { runtime.appendEntry(result, [value]) }
      return true
    }
    return .object(result)
  }

  /// Set.prototype.intersection ( other ).
  static func setIntersection(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let scope = runtime.heap.openRootScope()
    defer { runtime.heap.closeRootScope(scope) }
    let set = try runtime.thisCollection(call, .set, "Set.prototype.intersection")
    let (record, result) = try runtime.setOperands(set, call, copy: false)
    func keep(_ runtime: inout JSRuntime, _ value: JSValue) {
      if runtime.entryPosition(result, value) == nil { runtime.appendEntry(result, [value]) }
    }
    if Double(runtime.entryCount(set)) <= record.size {
      try runtime.forEachSetValue(set) { runtime, value throws(JSThrow) in
        if try runtime.otherHas(record, value) { keep(&runtime, value) }
        return true
      }
    } else {
      try runtime.forEachOtherKey(record) { runtime, value in
        if runtime.entryPosition(set, value) != nil { keep(&runtime, value) }
        return true
      }
    }
    return .object(result)
  }

  /// Set.prototype.difference ( other ).
  static func setDifference(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let scope = runtime.heap.openRootScope()
    defer { runtime.heap.closeRootScope(scope) }
    let set = try runtime.thisCollection(call, .set, "Set.prototype.difference")
    let (record, result) = try runtime.setOperands(set, call, copy: true)
    func drop(_ runtime: inout JSRuntime, _ value: JSValue) {
      if let position = runtime.entryPosition(result, value) {
        runtime.removeEntry(result, at: position, width: 1)
      }
    }
    if Double(runtime.entryCount(set)) <= record.size {
      // The copy, which no script can reach, holds the values to ask about
      // however `has` changes the Set.
      try runtime.forEachSetValue(result) { runtime, value throws(JSThrow) in
        if try runtime.otherHas(record, value) { drop(&runtime, value) }
        return true
      }
    } else {
      try runtime.forEachOtherKey(record) { runtime, value in
        drop(&runtime, value)
        return true
      }
    }
    return .object(result)
  }

  /// Set.prototype.symmetricDifference ( other ).
  static func setSymmetricDifference(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let scope = runtime.heap.openRootScope()
    defer { runtime.heap.closeRootScope(scope) }
    let set = try runtime.thisCollection(call, .set, "Set.prototype.symmetricDifference")
    let (record, result) = try runtime.setOperands(set, call, copy: false)
    let copy = { (runtime: inout JSRuntime) in runtime.copySetData(of: set, into: result) }
    try runtime.forEachOtherKey(record, opened: copy) { runtime, value in
      let inResult = runtime.entryPosition(result, value)
      if runtime.entryPosition(set, value) != nil {
        if let inResult { runtime.removeEntry(result, at: inResult, width: 1) }
      } else if inResult == nil {
        runtime.appendEntry(result, [value])
      }
      return true
    }
    return .object(result)
  }

  /// Set.prototype.isSubsetOf ( other ).
  static func setIsSubsetOf(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let scope = runtime.heap.openRootScope()
    defer { runtime.heap.closeRootScope(scope) }
    let set = try runtime.thisCollection(call, .set, "Set.prototype.isSubsetOf")
    let record = try runtime.setRecord(runtime.argument(call, 0))
    if Double(runtime.entryCount(set)) > record.size { return .false }
    return .boolean(
      try runtime.forEachSetValue(set) { runtime, value throws(JSThrow) in
        try runtime.otherHas(record, value)
      })
  }

  /// Set.prototype.isSupersetOf ( other ).
  static func setIsSupersetOf(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let scope = runtime.heap.openRootScope()
    defer { runtime.heap.closeRootScope(scope) }
    let set = try runtime.thisCollection(call, .set, "Set.prototype.isSupersetOf")
    let record = try runtime.setRecord(runtime.argument(call, 0))
    if Double(runtime.entryCount(set)) < record.size { return .false }
    return .boolean(
      try runtime.forEachOtherKey(record) { runtime, value in
        runtime.entryPosition(set, value) != nil
      })
  }

  /// Set.prototype.isDisjointFrom ( other ).
  static func setIsDisjointFrom(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let scope = runtime.heap.openRootScope()
    defer { runtime.heap.closeRootScope(scope) }
    let set = try runtime.thisCollection(call, .set, "Set.prototype.isDisjointFrom")
    let record = try runtime.setRecord(runtime.argument(call, 0))
    if Double(runtime.entryCount(set)) <= record.size {
      return .boolean(
        try runtime.forEachSetValue(set) { runtime, value throws(JSThrow) in
          try !runtime.otherHas(record, value)
        })
    }
    return .boolean(
      try runtime.forEachOtherKey(record) { runtime, value in
        runtime.entryPosition(set, value) == nil
      })
  }
}
