/// What the event loop keeps for one document and its `Window`.
struct DocumentState<Engine: ScriptEngine & ~Copyable> {
  /// The window's time origin, on the loop's clock
  /// (https://w3c.github.io/hr-time/#dfn-time-origin).
  let timeOrigin: Duration

  private(set) var isFullyActive: Bool

  /// How long the document had been fully active when ``isFullyActive`` last
  /// changed, and when that was. Timers wait for the document to have been
  /// fully active for their timeout, not necessarily consecutively.
  private var activeTimeAtLastChange: Duration = .zero
  private var lastChange: Duration

  /// The window's map of setTimeout and setInterval IDs, and the last ID it
  /// handed out.
  var timers: [Int32: TimerRecord<Engine.Callback>] = [:]
  var lastTimerID: Int32 = 0

  var animationFrameCallbacks = AnimationFrameCallbacks<Engine.Callback>()

  init(timeOrigin: Duration, isFullyActive: Bool) {
    self.timeOrigin = timeOrigin
    self.isFullyActive = isFullyActive
    lastChange = timeOrigin
  }

  /// How long the document has been fully active, in total, at `now`.
  func activeTime(at now: Duration) -> Duration {
    isFullyActive ? activeTimeAtLastChange + (now - lastChange) : activeTimeAtLastChange
  }

  /// When the document's total fully active time reaches `activeTime`, on the
  /// loop's clock, assuming it stays as it is now; nil if it is not fully
  /// active and has not reached it.
  func clockTime(whenActiveTimeReaches activeTime: Duration) -> Duration? {
    if activeTime <= activeTimeAtLastChange {
      return lastChange - (activeTimeAtLastChange - activeTime)
    }
    return isFullyActive ? lastChange + (activeTime - activeTimeAtLastChange) : nil
  }

  mutating func setFullyActive(_ fullyActive: Bool, at now: Duration) {
    guard fullyActive != isFullyActive else { return }
    activeTimeAtLastChange = activeTime(at: now)
    lastChange = now
    isFullyActive = fullyActive
  }
}
