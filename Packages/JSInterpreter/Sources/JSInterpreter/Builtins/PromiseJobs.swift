import JSHeap

/// Promise jobs (ECMA-262 sections 27.2.2.1 and 27.2.2.2). A job is an
/// object no script can reach, with internal slots of kind `promiseJob`:
/// `values[0]` says which job it is (`PromiseJobKind`), and the rest are
/// what its abstract closure captured.
enum PromiseJobKind: Double {
  /// A reaction: the capability's three values, the handler (undefined for
  /// none), whether it is a rejection, and the argument.
  case reaction = 0
  /// Adopting a thenable: the promise to resolve, the thenable, and its
  /// `then`.
  case resolveThenable = 1
}

extension JSRuntime {
  /// NewPromiseReactionJob ( reaction, argument ).
  ///
  /// ECMA-262 section 27.2.2.1: <https://tc39.es/ecma262/#sec-newpromisereactionjob>
  mutating func makeReactionJob(
    _ capability: PromiseCapability,
    handler: JSValue,
    isRejection: Bool,
    _ argument: JSValue
  ) -> JSObject {
    let values =
      [.number(PromiseJobKind.reaction.rawValue)] + capability.values
      + [handler, .boolean(isRejection), argument]
    return makeObject(prototype: currentRealm.objectPrototype, slots: .promiseJob, values: values)
  }

  /// NewPromiseResolveThenableJob ( promiseToResolve, thenable, then ).
  ///
  /// ECMA-262 section 27.2.2.2: <https://tc39.es/ecma262/#sec-newpromiseresolvethenablejob>
  mutating func makeResolveThenableJob(_ promise: JSObject, thenable: JSValue, then: JSValue)
    -> JSObject
  {
    makeObject(
      prototype: currentRealm.objectPrototype, slots: .promiseJob,
      values: [.number(PromiseJobKind.resolveThenable.rawValue), .object(promise), thenable, then])
  }

  /// Runs a job record. The caller keeps it rooted, and so everything it
  /// holds.
  mutating func runPromiseJob(_ record: JSObject) throws(JSThrow) {
    guard let values = heap.internalSlots(of: record)?.values,
      let kind = values.first?.number.flatMap(PromiseJobKind.init(rawValue:))
    else { return }
    switch kind {
    case .reaction:
      let capability = PromiseCapability(promise: values[1], resolve: values[2], reject: values[3])
      try runReactionJob(
        capability, handler: values[4], isRejection: values[5].boolean == true, values[6])
    case .resolveThenable:
      guard let promise = values[1].object else { return }
      try runResolveThenableJob(promise, thenable: values[2], then: values[3])
    }
  }

  /// The abstract closure of NewPromiseReactionJob.
  private mutating func runReactionJob(
    _ capability: PromiseCapability,
    handler: JSValue,
    isRejection: Bool,
    _ argument: JSValue
  ) throws(JSThrow) {
    var result = argument
    var isAbrupt = isRejection
    if !handler.isUndefined {
      do {
        result = try callFunction(handler, this: .undefined, arguments: [argument])
        isAbrupt = false
      } catch {
        if isInterrupted { throw error }
        result = error.value
        isAbrupt = true
      }
    }
    if capability.resolve.isUndefined { return }
    let settle = isAbrupt ? capability.reject : capability.resolve
    _ = try callFunction(settle, this: .undefined, arguments: [result])
  }

  /// The abstract closure of NewPromiseResolveThenableJob.
  private mutating func runResolveThenableJob(
    _ promise: JSObject,
    thenable: JSValue,
    then: JSValue
  ) throws(JSThrow) {
    let scope = heap.openRootScope()
    defer { heap.closeRootScope(scope) }
    let (resolve, reject) = createResolvingFunctions(promise)
    _ = heap.root(resolve)
    _ = heap.root(reject)
    do {
      _ = try callFunction(then, this: thenable, arguments: [resolve, reject])
    } catch {
      if isInterrupted { throw error }
      _ = try callFunction(reject, this: .undefined, arguments: [error.value])
    }
  }
}
