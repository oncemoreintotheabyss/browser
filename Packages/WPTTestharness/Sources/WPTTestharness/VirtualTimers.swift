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
  /// The timer, by its sequence, that was next when the page last waited for the network, and
  /// when the page first did while that timer was next.
  private var race: (sequence: Int, start: ContinuousClock.Instant)?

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

  /// The longest a timer may still have to go, in virtual milliseconds, to fire while the
  /// page waits for the network. A browser fires a timer of a few milliseconds long before any
  /// answer comes; a longer one races the network on margins that a run of many pages at once,
  /// which delays answers by up to seconds, cannot keep.
  static let longestRaceWithNetwork = 10

  /// The real time the page waits for the network, from when it first waits while such a
  /// timer is next, before the timer fires: room for the timer's own delay and a slow wake.
  static let raceWithNetwork = Duration.milliseconds(100)

  /// The real time at which the next timer fires if the page is still waiting for the network
  /// then, `raceWithNetwork` after the page first waited while it was next. Nil when no timer
  /// is due within `longestRaceWithNetwork`.
  func deadlineWhileWaiting(
    now instant: ContinuousClock.Instant = .now
  ) -> ContinuousClock.Instant? {
    guard let index = nextIndex(), timers[index].due - now <= Self.longestRaceWithNetwork else {
      return nil
    }
    let sequence = timers[index].sequence
    if race?.sequence != sequence { race = (sequence: sequence, start: instant) }
    return (race?.start ?? instant) + Self.raceWithNetwork
  }

  private func nextIndex() -> Int? {
    timers.indices.min { first, second in
      (timers[first].due, timers[first].sequence) < (timers[second].due, timers[second].sequence)
    }
  }
}
