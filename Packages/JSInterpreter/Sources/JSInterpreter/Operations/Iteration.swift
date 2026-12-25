import JSBytecode
import JSHeap

/// Iterator records in three registers (the iterator, its `next` method,
/// and whether it is done), and `for-in` enumeration in three (the keys,
/// the position, the object).
extension JSRuntime {
  /// GetIterator ( obj, sync ).
  ///
  /// ECMA-262 section 7.4.3: <https://tc39.es/ecma262/#sec-getiterator>
  mutating func getIterator(_ record: Register, _ iterable: JSValue, _ state: ExecutionState)
    throws(JSThrow)
  {
    let (iterator, next) = try iteratorAndNext(of: iterable)
    set(record, state, iterator)
    set(record.advanced(by: 1), state, next)
    set(record.advanced(by: 2), state, .false)
  }

  /// GetIterator, or with `method` GetIteratorFromMethod, which uses the
  /// @@iterator method already read instead of reading it again.
  ///
  /// ECMA-262 section 7.4.2: <https://tc39.es/ecma262/#sec-getiteratorfrommethod>
  mutating func iteratorAndNext(of iterable: JSValue, method known: JSValue? = nil)
    throws(JSThrow) -> (JSValue, JSValue)
  {
    let method: JSValue
    if let known {
      method = known
    } else {
      method = try getValue(iterable, .symbol(symbols.iterator))
    }
    guard heap.isCallable(method) else {
      throw makeError(.typeError, "\(describeForError(iterable)) is not iterable")
    }
    let iterator = try callFunction(method, this: iterable, arguments: [])
    guard iterator.isObject else {
      throw makeError(.typeError, "Result of the Symbol.iterator method is not an object")
    }
    let next = try getValue(iterator, keys.next)
    return (iterator, next)
  }

  /// IteratorStepValue: true with the value in `destination`, or false when
  /// the iterator is done. A record that threw is done.
  ///
  /// ECMA-262 section 7.4.10: <https://tc39.es/ecma262/#sec-iteratorstepvalue>
  mutating func iteratorStep(_ destination: Register, _ record: Register, _ state: ExecutionState)
    throws(JSThrow) -> Bool
  {
    let done = record.advanced(by: 2)
    if value(done, state) == .true { return false }
    set(done, state, .true)
    let result = try callFunction(
      value(record.advanced(by: 1), state), this: value(record, state), arguments: [])
    guard result.isObject else { throw makeError(.typeError, "Iterator result is not an object") }
    if toBoolean(try getValue(result, keys.done)) { return false }
    let element = try getValue(result, keys.value)
    set(destination, state, element)
    set(done, state, .false)
    return true
  }

  /// IteratorClose ( iteratorRecord, completion ), for a record that is not
  /// done. For a throw completion, whatever `return` does is ignored.
  ///
  /// ECMA-262 section 7.4.11: <https://tc39.es/ecma262/#sec-iteratorclose>
  mutating func iteratorClose(_ record: Register, isThrow: Bool, _ state: ExecutionState)
    throws(JSThrow)
  {
    let done = record.advanced(by: 2)
    if value(done, state) == .true { return }
    set(done, state, .true)
    let iterator = value(record, state)
    do throws(JSThrow) {
      let method = try getValue(iterator, keys.returnKey)
      if method.isNullish { return }
      let result = try callFunction(method, this: iterator, arguments: [])
      if !result.isObject, !isThrow {
        throw makeError(.typeError, "Iterator result is not an object")
      }
    } catch {
      if !isThrow { throw error }
    }
  }

  mutating func iteratorRest(_ destination: Register, _ record: Register, _ state: ExecutionState)
    throws(JSThrow)
  {
    let array = makeArray(state)
    set(destination, state, .object(array))
    let scratch = Register(UInt16(heap.registerCount - state.base))
    heap.pushRegisters(1)
    defer { heap.truncateRegisters(to: state.base + Int(scratch.index)) }
    while try iteratorStep(scratch, record, state) {
      try appendElement(.object(array), value(scratch, state))
    }
  }

  /// Every value an iterable produces, for spreading. The iterator and the
  /// values are rooted while user code runs.
  mutating func iterateToList(_ iterable: JSValue) throws(JSThrow) -> [JSValue] {
    let scope = heap.openRootScope()
    defer { heap.closeRootScope(scope) }
    let (iterator, next) = try iteratorAndNext(of: iterable)
    _ = heap.root(iterator)
    _ = heap.root(next)
    var values: [JSValue] = []
    while true {
      let result = try callFunction(next, this: iterator, arguments: [])
      guard result.isObject else { throw makeError(.typeError, "Iterator result is not an object") }
      _ = heap.root(result)
      if toBoolean(try getValue(result, keys.done)) { return values }
      let element = try getValue(result, keys.value)
      _ = heap.root(element)
      values.append(element)
    }
  }

  /// The keys `for-in` visits (EnumerateObjectProperties): the enumerable
  /// string keys of the object and its prototypes, each once, a key
  /// shadowed by a non-enumerable one not at all.
  ///
  /// ECMA-262 section 14.7.5.9: <https://tc39.es/ecma262/#sec-enumerate-object-properties>
  mutating func forInPrepare(_ first: Register, _ subject: JSValue, _ state: ExecutionState)
    throws(JSThrow)
  {
    var keyValues: [JSValue] = []
    var object: JSObject? = subject.isNullish ? nil : try toObject(subject)
    set(first.advanced(by: 2), state, object.map(JSValue.object) ?? .undefined)
    var visited: Set<PropertyKey> = []
    while let current = object {
      for key in try ownPropertyKeys(current) where key.symbol == nil && !visited.contains(key) {
        visited.insert(key)
        if try isEnumerableOwnProperty(current, key) {
          keyValues.append(heap.value(of: key))
        }
      }
      object = try getPrototypeOf(current)
    }
    set(first, state, .object(try makeArray(keyValues, prototype: realm(state).arrayPrototype)))
    set(first.advanced(by: 1), state, .number(0))
  }

  /// The next key still present, in `destination`; false when none is left.
  mutating func forInNext(_ destination: Register, _ first: Register, _ state: ExecutionState)
    throws(JSThrow) -> Bool
  {
    guard let keys = value(first, state).object,
      let object = value(first.advanced(by: 2), state).object
    else { return false }
    var position = UInt32(value(first.advanced(by: 1), state).number ?? 0)
    let length = heap.length(ofArray: keys)
    while position < length {
      let key = try get(keys, .index(position), receiver: .object(keys))
      position += 1
      set(first.advanced(by: 1), state, .number(Double(position)))
      if try hasProperty(object, toPropertyKey(key)) {
        set(destination, state, key)
        return true
      }
    }
    return false
  }
}
