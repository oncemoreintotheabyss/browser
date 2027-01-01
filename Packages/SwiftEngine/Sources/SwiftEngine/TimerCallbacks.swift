import EventLoop

/// The event loop's script engine, as far as timers go: each callback is a closure that runs
/// script in the page's realm, which reports its exceptions and drains its microtasks itself.
struct TimerCallbacks: ScriptEngine {
  typealias Callback = @MainActor () -> Void
  typealias Job = Never
  typealias Exception = Never

  let lent: LentContext

  /// Runs a callback as one of the page's tasks.
  let run: @MainActor (@escaping Callback) -> Void

  mutating func invoke(
    _ callback: @escaping Callback, arguments: CallbackArguments,
    context: inout EventLoopContext<Self>
  ) {
    lent.context = context
    MainActor.assumeIsolated { [run] in run(callback) }
    if let changed = lent.context { context = changed }
    lent.context = nil
  }

  mutating func run(_ job: Never, context: inout EventLoopContext<Self>) {}

  mutating func report(_ exception: Never, context: inout EventLoopContext<Self>) {}

  mutating func release(_ callback: @escaping Callback) {}
}

/// The event loop's context while a timer fires: the loop is running then, so a timer the
/// script sets or clears reaches the context through here.
final class LentContext {
  var context: EventLoopContext<TimerCallbacks>?
}
