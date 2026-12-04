extension EventLoopContext where Engine: ~Copyable {
  /// Run steps after a timeout
  /// (https://html.spec.whatwg.org/multipage/timers-and-user-prompts.html#run-steps-after-a-timeout):
  /// once `document` has been fully active for a further `milliseconds`
  /// (not necessarily consecutively), perform `completionSteps`.
  ///
  /// Step 4.2 orders timeouts with the same ordering identifier: one that
  /// started earlier with a timeout no longer than this one's completes
  /// first. Completing every timeout in order of due time, and timeouts due
  /// at the same time in the order they started, meets that for every
  /// ordering identifier at once, so the identifier is not needed.
  @discardableResult
  public mutating func runStepsAfterTimeout(
    document: DocumentID,
    milliseconds: Int,
    completionSteps: @escaping TimeoutCompletionSteps<Engine>
  ) -> TimeoutKey {
    let key = makeTimeoutKey()
    startTimeout(
      key: key, document: document, milliseconds: milliseconds, completionSteps: completionSteps)
    return key
  }

  mutating func makeTimeoutKey() -> TimeoutKey {
    lastTimeoutKey += 1
    return TimeoutKey(number: lastTimeoutKey)
  }

  mutating func startTimeout(
    key: TimeoutKey,
    document: DocumentID,
    milliseconds: Int,
    completionSteps: @escaping TimeoutCompletionSteps<Engine>
  ) {
    guard let state = documents[document] else { return }
    let timeout = PendingTimeout(
      key: key,
      document: document,
      dueActiveTime: state.activeTime(at: now) + .milliseconds(milliseconds),
      completionSteps: completionSteps
    )
    pendingTimeouts.append(timeout)
  }

  /// Stops waiting for the timeout `key`, so its steps never run.
  mutating func cancelTimeout(_ key: TimeoutKey) {
    pendingTimeouts.removeAll { $0.key == key }
  }

  /// When the next timeout completes on the loop's clock, or nil if none is
  /// waiting on a fully active document. A host waits until then.
  public var nextTimerDeadline: Duration? {
    pendingTimeouts.compactMap(clockTime(of:)).min()
  }

  private func clockTime(of timeout: PendingTimeout<Engine>) -> Duration? {
    documents[timeout.document]?.clockTime(whenActiveTimeReaches: timeout.dueActiveTime)
  }

  /// Steps 4.4 and 4.5 of "run steps after a timeout" for every timeout that
  /// is due now, in the order they became due.
  mutating func completeDueTimeouts() {
    let now = now
    let due = pendingTimeouts.enumerated().compactMap { started, timeout in
      clockTime(of: timeout).flatMap { $0 <= now ? (time: $0, started: started) : nil }
    }
    guard !due.isEmpty else { return }
    let ordered = due.sorted { ($0.time, $0.started) < ($1.time, $1.started) }
    let completing = ordered.map { pendingTimeouts[$0.started] }
    let completed = Set(completing.map(\.key))
    pendingTimeouts.removeAll { completed.contains($0.key) }
    for timeout in completing {
      timeout.completionSteps(&self)
    }
  }
}
