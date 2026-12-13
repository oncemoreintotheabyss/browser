/// Where a window realm's timers (`setTimeout()` and `setInterval()`) are scheduled: the
/// page's event loop.
///
/// The engine keeps each timer's handler and its arguments; the scheduler only decides when
/// a timer is due and calls its `fire` closure then, as a task: once for a timeout, every
/// interval for a repeating timer, until the timer is cleared.
///
/// https://html.spec.whatwg.org/multipage/timers-and-user-prompts.html#timer-initialisation-steps
@MainActor
public protocol TimerScheduling: AnyObject {
  /// Starts a timer that is due `timeout` milliseconds from now (zero or more), and returns
  /// its ID, which is greater than zero.
  func startTimer(timeout: Int, isRepeating: Bool, fire: @escaping @MainActor () -> Void) -> Int32

  /// Stops the timer with this ID, if there is one: `clearTimeout()` and `clearInterval()`.
  func clearTimer(_ id: Int32)
}
