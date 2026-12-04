import EventLoop

/// Names one of the fake engine's promises.
struct PromiseID: Hashable {
  let index: Int
}

/// What a promise handler returns: nothing, or a promise to adopt.
enum FakeValue {
  case undefined
  case promise(PromiseID)
}

typealias PromiseHandler = (
  inout FakeEngine, inout EventLoopContext<FakeEngine>
) throws(FakeException) -> FakeValue

/// A promise that can only be fulfilled, with its pending reactions.
struct FakePromise {
  var isFulfilled = false
  var reactions: [(handler: PromiseHandler, derived: PromiseID)] = []
}

/// The two kinds of promise job ECMA-262 makes.
enum FakePromiseJob {
  /// NewPromiseReactionJob: call the handler, then resolve the derived
  /// promise with what it returns.
  case reaction(handler: PromiseHandler, derived: PromiseID)

  /// NewPromiseResolveThenableJob: call `then` on the thenable with
  /// functions that resolve the promise.
  case resolveThenable(promise: PromiseID, thenable: PromiseID)
}

extension FakeEngine {
  /// `Promise.resolve()`.
  mutating func resolvedPromise() -> PromiseID {
    promises.append(FakePromise(isFulfilled: true))
    return PromiseID(index: promises.count - 1)
  }

  /// `promise.then(handler)`, returning the derived promise. A reaction to a
  /// fulfilled promise is queued as a job right away (HostEnqueuePromiseJob).
  mutating func then(
    _ promise: PromiseID,
    context: inout EventLoopContext<FakeEngine>,
    _ handler: @escaping PromiseHandler
  ) -> PromiseID {
    promises.append(FakePromise())
    let derived = PromiseID(index: promises.count - 1)
    addReaction(to: promise, handler: handler, derived: derived, context: &context)
    return derived
  }

  private mutating func addReaction(
    to promise: PromiseID,
    handler: @escaping PromiseHandler,
    derived: PromiseID,
    context: inout EventLoopContext<FakeEngine>
  ) {
    if promises[promise.index].isFulfilled {
      context.queueMicrotask(.job(.reaction(handler: handler, derived: derived)))
    } else {
      promises[promise.index].reactions.append((handler, derived))
    }
  }

  /// A promise resolve function called with `value`.
  mutating func resolve(
    _ promise: PromiseID,
    with value: FakeValue,
    context: inout EventLoopContext<FakeEngine>
  ) {
    switch value {
    case .promise(let thenable):
      context.queueMicrotask(.job(.resolveThenable(promise: promise, thenable: thenable)))
    case .undefined:
      promises[promise.index].isFulfilled = true
      let reactions = promises[promise.index].reactions
      promises[promise.index].reactions = []
      for reaction in reactions {
        context.queueMicrotask(
          .job(.reaction(handler: reaction.handler, derived: reaction.derived))
        )
      }
    }
  }

  mutating func runPromiseJob(
    _ job: FakePromiseJob,
    context: inout EventLoopContext<FakeEngine>
  ) throws(FakeException) {
    switch job {
    case .reaction(let handler, let derived):
      let value = try handler(&self, &context)
      resolve(derived, with: value, context: &context)
    case .resolveThenable(let promise, let thenable):
      // The reaction's handler is the promise's resolve function.
      addReaction(
        to: thenable,
        handler: { _, _ throws(FakeException) in .undefined },
        derived: promise,
        context: &context
      )
    }
  }
}
