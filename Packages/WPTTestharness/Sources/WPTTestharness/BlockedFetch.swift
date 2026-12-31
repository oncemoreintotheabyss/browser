import ScriptEngineInterface

/// A fetch the page's policy blocked, answered with a network error a millisecond later on the
/// page's clock. An answer that took no time would let a page that asks again at each answer
/// (a frame navigated to a blocked URL from its own `load` event) run forever: its other
/// fetches would never be answered, and the harness's timeout would never come due.
@MainActor
final class BlockedFetch: ResourceFetchCancelling {
  private let timers: any TimerScheduling
  private let timer: Int32

  init(timers: any TimerScheduling, answer: @escaping @MainActor () -> Void) {
    self.timers = timers
    timer = timers.startTimer(timeout: 1, isRepeating: false, fire: answer)
  }

  func cancel() { timers.clearTimer(timer) }
}
