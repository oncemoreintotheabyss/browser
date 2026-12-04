extension WindowEventLoop where Engine: ~Copyable {
  /// Perform a microtask checkpoint
  /// (https://html.spec.whatwg.org/multipage/webappapis.html#perform-a-microtask-checkpoint).
  public mutating func performMicrotaskCheckpoint() {
    // Steps 1 and 2: the reentrancy guard.
    guard !context.isPerformingMicrotaskCheckpoint else { return }
    context.isPerformingMicrotaskCheckpoint = true
    // Step 3: drain the queue, including microtasks queued while draining.
    while let microtask = context.microtaskQueue.dequeue() {
      let outerTask = context.currentlyRunningTask
      context.currentlyRunningTask = RunningTask(
        source: .microtask,
        document: nil,
        timerNestingLevel: nil
      )
      run(microtask)
      // The standard sets the currently running task back to null. A
      // checkpoint can run inside a task (after a callback the task invoked),
      // and the rest of that task is still running, so the outer task comes
      // back instead; see the Decisions in AGENT.md.
      context.currentlyRunningTask = outerTask
    }
    // Steps 4 to 6 are the engine's: notify about rejected promises, and
    // ClearKeptObjects. Indexed Database transactions are not modelled.
    // Script they run cannot start another checkpoint, since this one is not
    // over yet.
    context.scriptDepth += 1
    engine.finishMicrotaskCheckpoint(context: &context)
    context.scriptDepth -= 1
    // Step 7.
    context.isPerformingMicrotaskCheckpoint = false
  }

  /// Step 3.3: run one microtask.
  private mutating func run(_ microtask: Microtask<Engine>) {
    switch microtask {
    case .callback(let callback):
      invoke(callback)
      engine.release(callback)
    case .job(let job):
      runScript { engine, context throws(Engine.Exception) in
        try engine.run(job, context: &context)
      }
    case .steps(let steps):
      steps(&self)
    }
  }
}
