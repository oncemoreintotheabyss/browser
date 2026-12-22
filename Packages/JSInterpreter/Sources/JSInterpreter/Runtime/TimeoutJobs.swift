import JSHeap

/// A function the host asked the runtime to call once `deadline` passes,
/// rooted until then.
struct TimeoutCallback {
  let deadline: ContinuousClock.Instant
  let function: PersistentRoot
}

/// Timeout jobs (HostEnqueueTimeoutJob): the timeouts of
/// `Atomics.waitAsync`, and functions a host asks to call later, for its
/// `setTimeout`. The runtime never waits or keeps a clock running: the
/// host asks when the next one is due (`nextTimeoutDeadline`), waits until
/// then, runs the ones due (`runDueTimeoutJobs`), then its promise jobs.
///
/// ECMA-262 section 9.5.6: <https://tc39.es/ecma262/#sec-hostenqueuetimeoutjob>
extension JSRuntime {
  /// When the earliest timeout job is due, or nil when none waits.
  public var nextTimeoutDeadline: ContinuousClock.Instant? {
    let waiters = atomicsWaiters.compactMap(\.deadline)
    return (waiters + timeoutCallbacks.map(\.deadline)).min()
  }

  /// Queues a timeout job that calls `function` with no arguments and
  /// `this` undefined once `milliseconds` have passed.
  public mutating func enqueueTimeout(_ function: JSValue, afterMilliseconds milliseconds: Double) {
    let deadline = timeoutDeadline(afterMilliseconds: milliseconds) ?? .now
    timeoutCallbacks.append(
      TimeoutCallback(deadline: deadline, function: heap.makePersistentRoot(function)))
  }

  /// Runs the timeout jobs due by `now`: the waiters that time out, then
  /// the host's functions, earliest first and in the order they were
  /// queued. What a function throws is reported through `output`, as a
  /// promise job's is; only the step limit stops them.
  public mutating func runDueTimeoutJobs(now: ContinuousClock.Instant = .now) throws(JSThrow) {
    timeOutWaiters(dueBy: now)
    let due = timeoutCallbacks.enumerated().filter { $0.element.deadline <= now }
      .sorted { ($0.element.deadline, $0.offset) < ($1.element.deadline, $1.offset) }
      .map(\.element)
    timeoutCallbacks.removeAll { $0.deadline <= now }
    for (position, callback) in due.enumerated() {
      do {
        try callTimeoutFunction(callback)
      } catch {
        guard isInterrupted else {
          output("Uncaught in a timeout job: \(display(error.value))")
          continue
        }
        for unrun in due[(position + 1)...] { heap.releasePersistentRoot(unrun.function) }
        throw error
      }
    }
  }

  private mutating func callTimeoutFunction(_ callback: TimeoutCallback) throws(JSThrow) {
    defer { heap.releasePersistentRoot(callback.function) }
    _ = try callFunction(heap.value(of: callback.function), this: .undefined, arguments: [])
  }

  /// The time a timeout of `milliseconds` from now ends, or nil for one so
  /// long (+∞ among them) that it never does.
  func timeoutDeadline(afterMilliseconds milliseconds: Double) -> ContinuousClock.Instant? {
    // A thousand years is past any run; a Duration cannot hold much more.
    guard milliseconds < 3e13 else { return nil }
    return .now + .milliseconds(max(milliseconds, 0))
  }
}
