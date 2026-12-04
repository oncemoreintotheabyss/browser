extension EventLoopContext where Engine: ~Copyable {
  /// `setTimeout(handler, timeout)` on `document`'s window: the timer
  /// initialization steps with repeat false. Returns the timer's ID.
  ///
  /// `timeout` is the Web IDL `long` the bindings converted the argument to.
  /// The loop keeps `handler` until the timer is done and then releases it;
  /// if the document is unknown it keeps nothing and returns 0.
  public mutating func setTimeout(
    _ handler: Engine.Callback,
    timeout: Int32 = 0,
    document: DocumentID
  ) -> Int32 {
    initializeTimer(handler, timeout: Int(timeout), repeats: false, document: document)
  }

  /// `setInterval(handler, timeout)` on `document`'s window: the timer
  /// initialization steps with repeat true. Returns the timer's ID.
  public mutating func setInterval(
    _ handler: Engine.Callback,
    timeout: Int32 = 0,
    document: DocumentID
  ) -> Int32 {
    initializeTimer(handler, timeout: Int(timeout), repeats: true, document: document)
  }

  /// `clearTimeout(id)` and `clearInterval(id)`, which are the same: remove
  /// the window's map of setTimeout and setInterval IDs[id].
  ///
  /// Returns the timer's handler, which the loop no longer holds, so the
  /// caller releases it; nil if there was no such timer.
  public mutating func clearTimer(_ id: Int32, document: DocumentID) -> Engine.Callback? {
    guard let record = documents[document]?.timers.removeValue(forKey: id) else { return nil }
    // The timer's task finds its ID gone and does nothing; the wait has no
    // other observable effect, so it stops too, instead of waking the host.
    cancelTimeout(record.uniqueHandle)
    return record.handler
  }

  /// The timer initialization steps
  /// (https://html.spec.whatwg.org/multipage/timers-and-user-prompts.html#timer-initialisation-steps),
  /// from step 3. Steps 1 and 2 (string handlers, Trusted Types, CSP, and the
  /// callback's `this`) are the engine's, and are in its callback.
  mutating func initializeTimer(
    _ handler: Engine.Callback,
    timeout requested: Int,
    repeats: Bool,
    document: DocumentID,
    previousID: Int32? = nil
  ) -> Int32 {
    guard documents[document] != nil else { return 0 }
    // Step 3.
    let id = previousID ?? makeTimerID(document: document)
    // Step 4: a timer task's nesting level; 0 for any other task or a microtask.
    let nestingLevel = currentlyRunningTask?.timerNestingLevel ?? 0
    // Steps 5 and 6.
    var timeout = max(requested, 0)
    if nestingLevel > 5, timeout < 4 {
      timeout = 4
    }
    // Steps 10 to 14.
    let key = makeTimeoutKey()
    let taskNestingLevel = nestingLevel + 1
    startTimeout(key: key, document: document, milliseconds: timeout) { context in
      context.taskQueues.append(
        source: .timer,
        document: document,
        timerNestingLevel: taskNestingLevel
      ) { loop in
        loop.runTimerTask(id: id, uniqueHandle: key, document: document)
      }
    }
    documents[document]?.timers[id] = TimerRecord(
      uniqueHandle: key,
      handler: handler,
      timeout: timeout,
      repeats: repeats
    )
    // Step 15.
    return id
  }

  /// An integer greater than zero not already in the map of IDs: the next
  /// one after the last handed out.
  private mutating func makeTimerID(document: DocumentID) -> Int32 {
    guard var state = documents[document] else { return 0 }
    repeat {
      state.lastTimerID = state.lastTimerID == Int32.max ? 1 : state.lastTimerID + 1
    } while state.timers[state.lastTimerID] != nil
    documents[document]?.lastTimerID = state.lastTimerID
    return state.lastTimerID
  }
}
