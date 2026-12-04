/// Drives a window event loop on a ``ManualClock``, for tests and
/// simulations: time moves only when the host is told to move it, and every
/// run gives the same order.
public struct DeterministicHost<Engine: ScriptEngine & ~Copyable>: ~Copyable {
  public var loop: WindowEventLoop<Engine>
  public let clock: ManualClock

  /// How many tasks ``runUntilIdle()`` runs before deciding the loop will
  /// never be idle and stopping the program.
  public var taskLimit = 100_000

  public init(engine: consuming Engine, clock: ManualClock = ManualClock()) {
    self.clock = clock
    loop = WindowEventLoop(engine: engine, clock: clock)
  }

  /// Runs tasks until none is runnable, without moving the clock: tasks
  /// already queued, timers due now, and whatever they queue.
  public mutating func runUntilIdle() {
    var tasks = 0
    while loop.runNextTask() {
      tasks += 1
      precondition(tasks < taskLimit, "the event loop never became idle")
    }
  }

  /// Moves the clock forward by `duration`, stopping at each timer deadline
  /// on the way to run what became due, as a real host would have.
  public mutating func advance(by duration: Duration) {
    let end = clock.now + duration
    runUntilIdle()
    while let deadline = loop.nextTimerDeadline, deadline <= end {
      clock.advance(to: deadline)
      runUntilIdle()
    }
    clock.advance(to: end)
    runUntilIdle()
  }
}
