import JSBytecode
import JSHeap

/// An AsyncGeneratorRequest Record: the completion a resumption sends and
/// the promise it settles.
///
/// ECMA-262 section 27.6.3.1: <https://tc39.es/ecma262/#sec-asyncgeneratorrequest-records>
struct AsyncGeneratorRequest {
  /// How many values a request takes in the generator's internal slots.
  static let width = 3

  var mode: GeneratorResumption
  var value: JSValue
  var promise: JSObject
}

/// Async generators: a generator whose `next`, `return`, and `throw` queue
/// requests, each settled in order as the body yields or ends. The frame
/// suspends in the generator object for `yield` and `await` alike; an
/// `await` leaves the generator executing.
///
/// ECMA-262 section 27.6: <https://tc39.es/ecma262/#sec-asyncgenerator-objects>
extension JSRuntime {
  /// AsyncGeneratorEnqueue.
  mutating func enqueue(_ request: AsyncGeneratorRequest, _ generator: JSObject) {
    heap.withInternalSlots(of: generator) {
      $0.values += [.number(request.mode.rawValue), request.value, .object(request.promise)]
    }
  }

  /// The oldest request in the generator's queue, if any.
  func firstRequest(of generator: JSObject) -> AsyncGeneratorRequest? {
    guard let values = heap.internalSlots(of: generator)?.values else { return nil }
    let start = GeneratorSlot.allCases.count
    guard values.count >= start + AsyncGeneratorRequest.width,
      let mode = values[start].number.flatMap(GeneratorResumption.init),
      let promise = values[start + 2].object
    else { return nil }
    return AsyncGeneratorRequest(mode: mode, value: values[start + 1], promise: promise)
  }

  /// AsyncGeneratorCompleteStep: takes the oldest request off the queue
  /// and rejects its promise, or resolves it with an iterator result.
  ///
  /// ECMA-262 section 27.6.3.4: <https://tc39.es/ecma262/#sec-asyncgeneratorcompletestep>
  mutating func completeStep(
    _ generator: JSObject, isThrow: Bool, _ value: JSValue, done: Bool
  ) throws(JSThrow) {
    guard let request = firstRequest(of: generator) else { return }
    heap.withInternalSlots(of: generator) {
      let start = GeneratorSlot.allCases.count
      $0.values.removeSubrange(start..<start + AsyncGeneratorRequest.width)
    }
    if isThrow {
      rejectPromise(request.promise, value)
      return
    }
    let result = iteratorResult(value, done: done)
    try resolvePromise(request.promise, with: .object(result))
  }

  /// AsyncGeneratorYield, after the value is awaited: completes the oldest
  /// request with it, then goes on with the next request's completion if
  /// one is waiting, or suspends the frame until one comes.
  ///
  /// ECMA-262 section 27.6.3.8: <https://tc39.es/ecma262/#sec-asyncgeneratoryield>
  mutating func asyncGeneratorYield(
    _ generator: JSObject,
    _ value: JSValue,
    resume: Register,
    _ state: inout ExecutionState
  ) throws(JSThrow) -> JSValue? {
    try completeStep(generator, isThrow: false, value, done: false)
    if let next = firstRequest(of: generator) {
      set(resume, state, next.value)
      set(resume.advanced(by: 1), state, .number(next.mode.rawValue))
      return nil
    }
    suspend(generator, state, resume: resume)
    return try returnFromFrame(.undefined, &state)
  }

  /// The steps of AsyncGeneratorStart after the body ends: completes the
  /// oldest request with what the body returned or threw, then the rest.
  /// The specification takes the generator's context off the stack first,
  /// so they run in the realm of the context that resumed the generator.
  ///
  /// ECMA-262 section 27.6.3.3: <https://tc39.es/ecma262/#sec-asyncgeneratorstart>
  mutating func finishAsyncGenerator(
    _ generator: JSObject, isThrow: Bool, _ value: JSValue
  ) throws(JSThrow) {
    builtinCalls.append(BuiltinCall(frameCount: frames.count, realm: UInt32(callerRealmIndex)))
    defer { builtinCalls.removeLast() }
    setGeneratorState(generator, .drainingQueue)
    try completeStep(generator, isThrow: isThrow, value, done: true)
    try drainQueue(generator)
  }

  /// The realm of the execution context below the running frame: the
  /// built-in that pushed the frame, or the frame below it, or the main
  /// realm when the frame was run from Swift.
  var callerRealmIndex: Int {
    let below = frames.count - 1
    if let builtin = builtinCalls.last(where: { $0.frameCount <= below }),
      builtin.frameCount == below
    {
      return Int(builtin.realm)
    }
    guard below > 0 else { return 0 }
    return Int(codes[frames[below - 1].codeID].realm)
  }

  /// AsyncGeneratorDrainQueue: settles the requests a finished generator
  /// still has, awaiting the value of a `return` before settling it.
  ///
  /// ECMA-262 section 27.6.3.10: <https://tc39.es/ecma262/#sec-asyncgeneratordrainqueue>
  mutating func drainQueue(_ generator: JSObject) throws(JSThrow) {
    while let request = firstRequest(of: generator) {
      if request.mode == .return {
        try asyncGeneratorAwaitReturn(generator)
        return
      }
      let isThrow = request.mode == .throw
      let value = isThrow ? request.value : .undefined
      try completeStep(generator, isThrow: isThrow, value, done: true)
    }
    setGeneratorState(generator, .completed)
  }

  /// AsyncGeneratorAwaitReturn: awaits the value of the oldest request, a
  /// `return`, then completes it with what the value settles to.
  ///
  /// ECMA-262 section 27.6.3.9: <https://tc39.es/ecma262/#sec-asyncgeneratorawaitreturn>
  mutating func asyncGeneratorAwaitReturn(_ generator: JSObject) throws(JSThrow) {
    guard let request = firstRequest(of: generator) else { return }
    let promise: JSValue
    do {
      promise = try promiseResolve(.object(currentRealm[.promiseConstructor]), request.value)
    } catch {
      if isInterrupted { throw error }
      try completeStep(generator, isThrow: true, error.value, done: true)
      try drainQueue(generator)
      return
    }
    guard let promise = promise.object else { return }
    let data = JSValue.object(generator)
    let onFulfilled = makeClosure(.asyncGeneratorAwaitReturnFulfilled, length: 1, data: data)
    let onRejected = makeClosure(.asyncGeneratorAwaitReturnRejected, length: 1, data: data)
    performPromiseThen(promise, onFulfilled: .object(onFulfilled), onRejected: .object(onRejected))
  }

  /// AsyncGeneratorAwaitReturn's fulfilledClosure.
  static func asyncGeneratorAwaitReturnFulfilled(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    guard let generator = call.data.object else { return .undefined }
    try runtime.completeStep(generator, isThrow: false, runtime.argument(call, 0), done: true)
    try runtime.drainQueue(generator)
    return .undefined
  }

  /// AsyncGeneratorAwaitReturn's rejectedClosure.
  static func asyncGeneratorAwaitReturnRejected(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    guard let generator = call.data.object else { return .undefined }
    try runtime.completeStep(generator, isThrow: true, runtime.argument(call, 0), done: true)
    try runtime.drainQueue(generator)
    return .undefined
  }

  /// AsyncGeneratorResume: runs the suspended generator with the
  /// completion until it yields, awaits, or ends.
  ///
  /// ECMA-262 section 27.6.3.6: <https://tc39.es/ecma262/#sec-asyncgeneratorresume>
  mutating func resumeAsyncGenerator(
    _ generator: JSObject,
    with resumption: GeneratorResumption,
    _ sent: JSValue,
    wasStarted: Bool
  ) throws(JSThrow) {
    if nestedRuns >= maximumNestedRuns {
      throw makeError(.rangeError, "Maximum call stack size exceeded")
    }
    nestedRuns += 1
    defer { nestedRuns -= 1 }
    restoreFrame(of: generator, resumption: resumption, sent: sent, wasStarted: wasStarted)
    setGeneratorState(generator, .executing)
    _ = try run()
  }
}
