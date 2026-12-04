extension WindowEventLoop where Engine: ~Copyable {
  /// When the next timer is due on the loop's clock, or nil if none is
  /// waiting. A host that finds no runnable task sleeps until then.
  public var nextTimerDeadline: Duration? { context.nextTimerDeadline }

  /// The steps of the task the timer initialization steps queue when a
  /// timer's timeout completes: step 9.
  mutating func runTimerTask(id: Int32, uniqueHandle: TimeoutKey, document: DocumentID) {
    // Steps 9.2 and 9.3: the timer was cleared, perhaps with its ID reused.
    guard let record = context.documents[document]?.timers[id],
      record.uniqueHandle == uniqueHandle
    else { return }
    // Steps 9.4 to 9.6 (scripting disabled, timing info) are not modelled.
    // Steps 9.7 and 9.8: the engine's callback is either a function with its
    // arguments or a string of code to run as a classic script.
    invoke(record.handler)
    // Steps 9.9 and 9.10: the handler cleared its own timer.
    guard context.documents[document]?.timers[id]?.uniqueHandle == uniqueHandle else { return }
    if record.repeats {
      // Step 11.
      _ = context.initializeTimer(
        record.handler,
        timeout: record.timeout,
        repeats: true,
        document: document,
        previousID: id
      )
    } else {
      // Step 12.
      context.documents[document]?.timers[id] = nil
      engine.release(record.handler)
    }
  }
}
