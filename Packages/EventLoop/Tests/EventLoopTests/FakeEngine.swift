import EventLoop

/// What a fake script does when called: Swift standing in for JavaScript.
typealias FakeScript = (
  inout FakeEngine, inout EventLoopContext<FakeEngine>, CallbackArguments
) throws(FakeException) -> Void

/// A callback a fake script made, with a name to log.
struct FakeCallback {
  let name: String
  let body: FakeScript
}

struct FakeException: Error, Equatable {
  let message: String
}

/// A script engine for tests: callbacks are Swift closures, everything
/// observable goes in ``log``, and promises are just enough of ECMAScript's to
/// order their jobs the way it does. It is noncopyable, like the real one.
struct FakeEngine: ScriptEngine, ~Copyable {
  typealias Callback = FakeCallback
  typealias Job = FakePromiseJob
  typealias Exception = FakeException

  var log: [String] = []
  var released: [String] = []
  var promises: [FakePromise] = []
  var checkpointsFinished = 0

  /// The DOM's "mutation observer microtask queued" flag, for scripts that
  /// stand in for a mutation observer.
  var mutationObserverMicrotaskQueued = false

  mutating func invoke(
    _ callback: FakeCallback,
    arguments: CallbackArguments,
    context: inout EventLoopContext<FakeEngine>
  ) throws(FakeException) {
    try callback.body(&self, &context, arguments)
  }

  mutating func run(
    _ job: FakePromiseJob,
    context: inout EventLoopContext<FakeEngine>
  ) throws(FakeException) {
    try runPromiseJob(job, context: &context)
  }

  mutating func report(_ exception: FakeException, context: inout EventLoopContext<FakeEngine>) {
    log.append("report \(exception.message)")
  }

  mutating func release(_ callback: FakeCallback) {
    released.append(callback.name)
  }

  mutating func finishMicrotaskCheckpoint(context: inout EventLoopContext<FakeEngine>) {
    checkpointsFinished += 1
  }
}

/// A callback named `name` that runs `body`.
func callback(_ name: String, _ body: @escaping FakeScript) -> FakeCallback {
  FakeCallback(name: name, body: body)
}

/// A callback named `name` that only logs its name.
func logging(_ name: String) -> FakeCallback {
  FakeCallback(name: name) { engine, _, _ throws(FakeException) in
    engine.log.append(name)
  }
}
