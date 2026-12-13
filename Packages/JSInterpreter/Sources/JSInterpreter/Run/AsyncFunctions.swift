import JSBytecode
import JSHeap

/// Async functions: a call runs the function's frame at once and returns
/// its promise. `await` suspends the frame the way `yield` does (in a
/// record of kind `asyncFunction`, with the generator's slots and the
/// promise), and the reactions it adds to the awaited promise resume it
/// from a job.
///
/// ECMA-262 section 27.7: <https://tc39.es/ecma262/#sec-async-function-objects>
extension JSRuntime {
  mutating func executeAsyncFunction(_ instruction: Instruction, _ state: inout ExecutionState)
    throws(JSThrow) -> JSValue?
  {
    switch instruction {
    case .asyncFunctionStart(let register):
      set(register, state, .object(makeAsyncFunctionRecord(state)))
    case .await(let resume, let source, let record):
      guard let object = value(record, state).object else { return nil }
      try awaitValue(value(source, state), resuming: object, state)
      suspend(object, state, resume: resume)
      if hasSlots(.object(object), .asyncGenerator) { setGeneratorState(object, .executing) }
      return try returnFromFrame(asyncFunctionPromise(.object(object)), &state)
    case .asyncFunctionResolve(let record, let source):
      if let generator = asyncGenerator(in: record, state) {
        try finishAsyncGenerator(generator, isThrow: false, value(source, state))
        return try returnFromFrame(.undefined, &state)
      }
      let promise = asyncFunctionPromise(value(record, state))
      if let object = promise.object { try resolvePromise(object, with: value(source, state)) }
      return try returnFromFrame(promise, &state)
    case .asyncFunctionReject(let record, let source):
      if let generator = asyncGenerator(in: record, state) {
        try finishAsyncGenerator(generator, isThrow: true, value(source, state))
        return try returnFromFrame(.undefined, &state)
      }
      let promise = asyncFunctionPromise(value(record, state))
      if let object = promise.object { rejectPromise(object, value(source, state)) }
      return try returnFromFrame(promise, &state)
    default: break
    }
    return nil
  }

  /// The promise NewPromiseCapability(%Promise%) would make, and the
  /// record the frame suspends in.
  private mutating func makeAsyncFunctionRecord(_ state: ExecutionState) -> JSObject {
    let realm = realms[state.realm]
    let promise = makePromise(prototype: realm[.promisePrototype])
    var values = [JSValue](repeating: .undefined, count: GeneratorSlot.allCases.count)
    values[GeneratorSlot.code.rawValue] = .number(Double(state.codeID))
    values[GeneratorSlot.yieldsResult.rawValue] = .false
    values[GeneratorSlot.promise.rawValue] = .object(promise)
    return makeObject(prototype: realm.objectPrototype, slots: .asyncFunction, values: values)
  }

  /// The async generator in the register, if it holds one rather than an
  /// async function's record.
  private func asyncGenerator(in register: Register, _ state: ExecutionState) -> JSObject? {
    let record = value(register, state)
    return hasSlots(record, .asyncGenerator) ? record.object : nil
  }

  private func asyncFunctionPromise(_ record: JSValue) -> JSValue {
    record.object.flatMap { generatorSlot($0, .promise) } ?? .undefined
  }

  /// Await ( value ), up to suspending: the value as a promise of
  /// %Promise%, with reactions that resume the record's frame.
  ///
  /// ECMA-262 section 6.2.3.1: <https://tc39.es/ecma262/#await>
  private mutating func awaitValue(
    _ awaited: JSValue,
    resuming record: JSObject,
    _ state: ExecutionState
  ) throws(JSThrow) {
    let constructor = realms[state.realm][.promiseConstructor]
    guard let promise = try promiseResolve(.object(constructor), awaited).object else { return }
    let onFulfilled = makeClosure(.asyncFunctionAwaitFulfilled, length: 1, data: .object(record))
    let onRejected = makeClosure(.asyncFunctionAwaitRejected, length: 1, data: .object(record))
    performPromiseThen(promise, onFulfilled: .object(onFulfilled), onRejected: .object(onRejected))
  }

  /// Await Fulfilled Functions: resumes the frame with the value.
  static func asyncFunctionAwaitFulfilled(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    try runtime.resumeAsyncFunction(call.data, with: .next, runtime.argument(call, 0))
    return .undefined
  }

  /// Await Rejected Functions: resumes the frame by throwing the reason
  /// where it awaited.
  static func asyncFunctionAwaitRejected(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    try runtime.resumeAsyncFunction(call.data, with: .throw, runtime.argument(call, 0))
    return .undefined
  }

  /// Puts the suspended frame back and runs it to its next `await` or its
  /// end; either settles nothing here, since the frame's own instructions
  /// settle the promise.
  private mutating func resumeAsyncFunction(
    _ record: JSValue,
    with resumption: GeneratorResumption,
    _ sent: JSValue
  ) throws(JSThrow) {
    guard let object = record.object,
      hasSlots(record, .asyncFunction) || hasSlots(record, .asyncGenerator)
    else { return }
    if nestedRuns >= maximumNestedRuns {
      throw makeError(.rangeError, "Maximum call stack size exceeded")
    }
    nestedRuns += 1
    defer { nestedRuns -= 1 }
    restoreFrame(of: object, resumption: resumption, sent: sent, wasStarted: true)
    _ = try run()
  }
}
