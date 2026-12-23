import ScriptEngineInterface

/// The page's timers on a virtual clock: due timers fire in order of their deadlines, and
/// time jumps to the next deadline instead of passing, so a page that waits a second costs
/// nothing. Timers due at the same time fire in the order they were started.
@MainActor
final class VirtualTimers: TimerScheduling {
  private struct Timer {
    let id: Int32
    let sequence: Int
    let due: Int
    let interval: Int?
    let fire: @MainActor () -> Void
  }

  private var timers: [Timer] = []
  private var nextID: Int32 = 1
  private var sequence = 0

  /// Milliseconds since the page started.
  private(set) var now = 0

  /// Told the clock's new time, in milliseconds, each time it moves, before the timer fires.
  var onAdvance: (@MainActor (Int) -> Void)?

  func startTimer(timeout: Int, isRepeating: Bool, fire: @escaping @MainActor () -> Void) -> Int32 {
    let id = nextID
    nextID += 1
    sequence += 1
    let timer = Timer(
      id: id, sequence: sequence, due: now + timeout, interval: isRepeating ? timeout : nil,
      fire: fire)
    timers.append(timer)
    return id
  }

  func clearTimer(_ id: Int32) {
    timers.removeAll { $0.id == id }
  }

  /// Fires timers until `isFinished` says so, none is left, or the clock passes `limit`
  /// milliseconds.
  func run(until isFinished: () -> Bool, limit: Int) {
    while !isFinished(), fireNext(limit: limit) {}
  }

  /// Fires the next timer already due, without moving the clock; false when there is none.
  func fireDue() -> Bool {
    fireNext(limit: now)
  }

  /// Fires the next timer due by `limit` milliseconds, moving the clock to it; false when
  /// there is none.
  func fireNext(limit: Int) -> Bool {
    guard let index = nextIndex(), timers[index].due <= limit else { return false }
    let timer = timers[index]
    if timer.due != now {
      now = timer.due
      onAdvance?(now)
    }
    if let interval = timer.interval {
      sequence += 1
      timers[index] = Timer(
        id: timer.id, sequence: sequence, due: now + max(interval, 1), interval: interval,
        fire: timer.fire)
    } else {
      timers.remove(at: index)
    }
    timer.fire()
    return true
  }

  private func nextIndex() -> Int? {
    timers.indices.min { first, second in
      (timers[first].due, timers[first].sequence) < (timers[second].due, timers[second].sequence)
    }
  }
}
