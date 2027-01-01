/// Drives a window event loop on the main actor, for the app.
///
/// The loop, its engine, and every task live on the main actor, so they need
/// no locks and nothing in them needs to be `Sendable`. The host runs a batch
/// of ready tasks, then sleeps on the `ContinuousClock` until the next timer
/// or frame, yielding to the rest of the main actor's work in between.
///
/// Rendering opportunities come either from the host's own fixed-interval
/// frames (`frameInterval`, only while something wants a frame) or from the
/// app's display link (a SwiftUI `TimelineView(.animation)`, for example)
/// calling ``renderingOpportunity()``.
@MainActor
public final class MainActorHost<Engine: ScriptEngine & ~Copyable> {
  public var loop: WindowEventLoop<Engine>

  /// The time between the host's own rendering opportunities, or nil if the
  /// app provides them.
  public var frameInterval: Duration?

  /// How many tasks run before the host yields to other main actor work.
  public var taskBatchSize = 64

  /// The least time the host sleeps when only timers are waiting, which makes them late and
  /// wakes the processor less often: for a page nobody is looking at. Nil, as it is at first,
  /// to wake as each is due. Frames and ``wake()`` are not held back.
  public var leastSleep: Duration? {
    didSet { if leastSleep != oldValue { wake() } }
  }

  public private(set) var isRunning = false

  private let clock: ContinuousEventLoopClock
  private var lastFrame: Duration = .zero
  private var renderingRequested = false
  private var driver: Task<Void, Never>?

  public init(
    engine: consuming Engine,
    frameInterval: Duration? = .seconds(1) / 60,
    renderingSteps: RenderingSteps<Engine> = RenderingSteps()
  ) {
    let clock = ContinuousEventLoopClock()
    self.clock = clock
    self.frameInterval = frameInterval
    loop = WindowEventLoop(engine: engine, clock: clock, renderingSteps: renderingSteps)
  }

  /// Starts driving the loop. The host keeps itself alive until ``stop()``.
  public func start() {
    isRunning = true
    wake()
  }

  public func stop() {
    isRunning = false
    driver?.cancel()
    driver = nil
  }

  /// Runs ready work soon, instead of at the deadline the host is sleeping
  /// until. Call it after queuing a task or a timer from outside the loop's
  /// own tasks (a network response, user input).
  public func wake() {
    guard isRunning else { return }
    driver?.cancel()
    driver = Task { await self.drive() }
  }

  /// Asks for a frame from the host's own frames even if no animation frame
  /// callback is waiting, because something else needs painting.
  public func requestRendering() {
    renderingRequested = true
    wake()
  }

  /// A rendering opportunity from the app's display link.
  public func renderingOpportunity() {
    lastFrame = clock.now
    renderingRequested = false
    loop.renderingOpportunity()
    wake()
  }

  /// Runs what is ready now: the host's frame if one is due, then up to
  /// ``taskBatchSize`` tasks. Returns when it should run again on the loop's
  /// clock (now, if tasks are left), or nil if nothing is waiting.
  public func runReadyWork() -> Duration? {
    if let frame = nextFrame, frame <= clock.now {
      renderingOpportunity()
    }
    var tasks = 0
    while tasks < taskBatchSize, loop.runNextTask() {
      tasks += 1
    }
    if tasks == taskBatchSize, leastSleep == nil || loop.context.hasRunnableTask {
      return clock.now
    }
    return [nextTimerWake, nextFrame].compactMap(\.self).min()
  }

  /// When the host wakes for its timers.
  private var nextTimerWake: Duration? {
    guard let deadline = loop.nextTimerDeadline, let leastSleep else {
      return loop.nextTimerDeadline
    }
    return max(deadline, clock.now + leastSleep)
  }

  /// When the host's next frame comes, if it provides frames and something
  /// wants one.
  private var nextFrame: Duration? {
    guard let frameInterval, renderingRequested || loop.context.hasAnimationFrameCallbacks else {
      return nil
    }
    return lastFrame + frameInterval
  }

  private func drive() async {
    while isRunning, !Task.isCancelled {
      guard let wakeTime = runReadyWork() else { return }
      if wakeTime > clock.now {
        do {
          try await Task.sleep(until: clock.instant(at: wakeTime), clock: .continuous)
        } catch {
          return
        }
      } else {
        await Task.yield()
      }
    }
  }
}
