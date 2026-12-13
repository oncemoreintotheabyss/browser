import ScriptEngineInterface

/// Timers on a clock the test moves: `runAll()` fires every timer in order of when it is
/// due until none is left, a repeating timer again each interval.
@MainActor
final class ManualTimers: TimerScheduling {
  private struct Timer {
    let id: Int32
    var due: Int
    let interval: Int?
    let fire: @MainActor () -> Void
  }

  private var timers: [Timer] = []
  private var nextID: Int32 = 1
  private var now = 0

  func startTimer(timeout: Int, isRepeating: Bool, fire: @escaping @MainActor () -> Void) -> Int32 {
    let id = nextID
    nextID += 1
    timers.append(
      Timer(id: id, due: now + timeout, interval: isRepeating ? timeout : nil, fire: fire))
    return id
  }

  func clearTimer(_ id: Int32) {
    timers.removeAll { $0.id == id }
  }

  func runAll() {
    while let index = timers.indices.min(by: { timers[$0].due < timers[$1].due }) {
      let timer = timers[index]
      now = timer.due
      if let interval = timer.interval {
        timers[index].due = now + max(interval, 1)
      } else {
        timers.remove(at: index)
      }
      timer.fire()
    }
  }
}
