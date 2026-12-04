/// Drives a window event loop on a ``ManualClock``, for tests and
/// simulations: time moves only when the host is told to move it, rendering
/// opportunities come at fixed times, and every run gives the same order.
public struct DeterministicHost<Engine: ScriptEngine & ~Copyable>: ~Copyable {
  public var loop: WindowEventLoop<Engine>
  public let clock: ManualClock

  /// The time between the fake display's rendering opportunities, or nil
  /// for none but those ``renderFrame()`` provides.
  public let frameInterval: Duration?

  /// When the fake display's next rendering opportunity comes.
  public private(set) var nextFrame: Duration?

  /// How many tasks ``runUntilIdle()`` runs before deciding the loop will
  /// never be idle and stopping the program.
  public var taskLimit = 100_000

  public init(
    engine: consuming Engine,
    clock: ManualClock = ManualClock(),
    frameInterval: Duration? = nil,
    renderingSteps: RenderingSteps<Engine> = RenderingSteps()
  ) {
    self.clock = clock
    self.frameInterval = frameInterval
    nextFrame = frameInterval.map { clock.now + $0 }
    loop = WindowEventLoop(engine: engine, clock: clock, renderingSteps: renderingSteps)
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

  /// A rendering opportunity now, and the tasks that follow it.
  public mutating func renderFrame() {
    loop.renderingOpportunity()
    runUntilIdle()
  }

  /// Moves the clock forward by `duration`, stopping at each timer deadline
  /// and rendering opportunity on the way to run what became due, as a real
  /// host would have. When a timer and a frame are due at the same time, the
  /// timer's task runs first.
  public mutating func advance(by duration: Duration) {
    let end = clock.now + duration
    runUntilIdle()
    while let event = nextEvent, event <= end {
      clock.advance(to: event)
      runUntilIdle()
      if let frame = nextFrame, let frameInterval, frame <= clock.now {
        nextFrame = frame + frameInterval
        renderFrame()
      }
    }
    clock.advance(to: end)
    runUntilIdle()
  }

  private var nextEvent: Duration? {
    [loop.nextTimerDeadline, nextFrame].compactMap(\.self).min()
  }
}
