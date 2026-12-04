/// Milliseconds, as the High Resolution Time standard's `DOMHighResTimeStamp`.
public typealias DOMHighResTimeStamp = Double

/// What the event loop passes to a callback, besides the arguments the engine
/// bound to it when it made the callback (a timer's extra arguments).
public enum CallbackArguments: Equatable, Sendable {
  /// No arguments: timers and `queueMicrotask` callbacks.
  case none

  /// One `DOMHighResTimeStamp`: an animation frame callback's `time`.
  case timestamp(DOMHighResTimeStamp)
}

/// The script engine, as the event loop sees it.
///
/// The event loop never runs script itself. When the HTML standard says to
/// invoke a callback or run a job, the loop calls the engine, and when the call
/// returns it performs "clean up after running script": if no script is left on
/// the JavaScript execution context stack, it performs a microtask checkpoint
/// (https://html.spec.whatwg.org/multipage/webappapis.html#clean-up-after-running-script).
///
/// The engine may be noncopyable. The loop owns it and passes it `inout`, and
/// every call gives the engine the rest of the loop (``EventLoopContext``)
/// `inout` as well, so script can queue microtasks and tasks, set and clear
/// timers, and request animation frames while it runs. Because the loop holds
/// only the engine's own handles (``Callback`` and ``Job``), never its values,
/// the engine chooses when to collect garbage; a handle the loop holds must
/// keep its target alive until the loop gives it back with ``release(_:)``.
public protocol ScriptEngine: ~Copyable {
  /// Something script supplied to be called later: a timer's handler (a
  /// function with its bound arguments, or a string of code), an animation
  /// frame callback, or a `queueMicrotask` callback.
  associatedtype Callback

  /// A job the engine asked the loop to run as a microtask, such as a promise
  /// reaction job from HostEnqueuePromiseJob.
  associatedtype Job

  /// What a callback or job throws.
  associatedtype Exception: Error

  /// Calls `callback` with `arguments`. The loop has already prepared to run
  /// script, and cleans up afterwards.
  mutating func invoke(
    _ callback: Callback,
    arguments: CallbackArguments,
    context: inout EventLoopContext<Self>
  ) throws(Exception)

  /// Runs `job`, which the engine queued with
  /// ``EventLoopContext/queueMicrotask(_:)``. The job is used up.
  mutating func run(_ job: Job, context: inout EventLoopContext<Self>) throws(Exception)

  /// Reports an exception a callback or job threw, as "report an exception"
  /// says: usually by firing an `error` event at the global object
  /// (https://html.spec.whatwg.org/multipage/webappapis.html#report-an-exception).
  mutating func report(_ exception: Exception, context: inout EventLoopContext<Self>)

  /// Tells the engine the loop will not call `callback` again, so it may stop
  /// keeping it alive.
  mutating func release(_ callback: Callback)

  /// Steps 4 to 6 of "perform a microtask checkpoint", after the microtask
  /// queue is empty: notify about rejected promises (which fires
  /// `unhandledrejection` events and reports what their listeners throw), and
  /// perform ClearKeptObjects
  /// (https://html.spec.whatwg.org/multipage/webappapis.html#perform-a-microtask-checkpoint).
  /// Does nothing unless the engine implements it.
  mutating func finishMicrotaskCheckpoint(context: inout EventLoopContext<Self>)
}

extension ScriptEngine where Self: ~Copyable {
  public mutating func finishMicrotaskCheckpoint(context: inout EventLoopContext<Self>) {}
}
