import JSBytecode
import JSHeap

/// The steps of `for await` that are not `await` itself: GetIterator with
/// the async hint, calling `next`, reading a result, and the call to
/// `return` that starts AsyncIteratorClose. The record is the three
/// registers of `getIterator` (the iterator, its `next` method, and whether
/// it is done).
extension JSRuntime {
  mutating func executeAsyncIteration(_ instruction: Instruction, _ state: inout ExecutionState)
    throws(JSThrow)
  {
    switch instruction {
    case .getAsyncIterator(let record, let iterable):
      try getAsyncIterator(record, value(iterable, state), state)
    case .iteratorNext(let destination, let record):
      let result = try callFunction(
        value(record.advanced(by: 1), state), this: value(record, state), arguments: [])
      set(destination, state, result)
    case .iteratorResultValue(let destination, let result, let label):
      if try !iteratorResultValue(destination, value(result, state), state) {
        try jump(to: label, &state)
      }
    case .asyncIteratorReturn(let destination, let record, let label):
      if try !asyncIteratorReturn(destination, record, state) { try jump(to: label, &state) }
    case .throwIfNotObject(let register):
      if !value(register, state).isObject {
        throw makeError(.typeError, "Iterator result is not an object")
      }
    case .throwTypeError(let message):
      throw makeError(.typeError, constantText(message, state))
    case .throwReferenceError(let message):
      throw makeError(.referenceError, constantText(message, state))
    default: try executeClass(instruction, &state)
    }
  }

  /// GetIterator ( obj, async ): @@asyncIterator's iterator, or else
  /// @@iterator's wrapped by CreateAsyncFromSyncIterator.
  ///
  /// ECMA-262 section 7.4.3: <https://tc39.es/ecma262/#sec-getiterator>
  private mutating func getAsyncIterator(
    _ record: Register, _ iterable: JSValue, _ state: ExecutionState
  ) throws(JSThrow) {
    let method = try getMethod(iterable, .symbol(symbols.asyncIterator))
    let iterator: JSValue
    if method.isUndefined {
      let (syncIterator, syncNext) = try iteratorAndNext(of: iterable)
      iterator = .object(createAsyncFromSyncIterator(syncIterator, next: syncNext))
    } else {
      iterator = try callFunction(method, this: iterable, arguments: [])
      guard iterator.isObject else {
        throw makeError(.typeError, "Result of the Symbol.asyncIterator method is not an object")
      }
    }
    set(record, state, iterator)
    set(record.advanced(by: 1), state, try getValue(iterator, keys.next))
    set(record.advanced(by: 2), state, .false)
  }

  /// IteratorComplete and IteratorValue: false when the result is done,
  /// else true with its value in `destination`.
  private mutating func iteratorResultValue(
    _ destination: Register, _ result: JSValue, _ state: ExecutionState
  ) throws(JSThrow) -> Bool {
    guard result.isObject else { throw makeError(.typeError, "Iterator result is not an object") }
    if toBoolean(try getValue(result, keys.done)) { return false }
    set(destination, state, try getValue(result, keys.value))
    return true
  }

  /// AsyncIteratorClose's steps before its Await: false when the record is
  /// done or the iterator has no `return`, else true with what `return`
  /// returned in `destination`.
  ///
  /// ECMA-262 section 7.4.13: <https://tc39.es/ecma262/#sec-asynciteratorclose>
  private mutating func asyncIteratorReturn(
    _ destination: Register, _ record: Register, _ state: ExecutionState
  ) throws(JSThrow) -> Bool {
    let done = record.advanced(by: 2)
    if value(done, state) == .true { return false }
    set(done, state, .true)
    let iterator = value(record, state)
    let method = try getMethod(iterator, keys.returnKey)
    if method.isUndefined { return false }
    set(destination, state, try callFunction(method, this: iterator, arguments: []))
    return true
  }

  /// The text of a string constant of the running code, for an error's
  /// message.
  private func constantText(_ index: ConstantIndex, _ state: ExecutionState) -> String {
    guard case .string(let units) = codes[state.codeID].block.constants[Int(index.index)] else {
      return ""
    }
    return String(decoding: units, as: UTF16.self)
  }
}
