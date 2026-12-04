/// A window event loop
/// (https://html.spec.whatwg.org/multipage/webappapis.html#window-event-loop).
///
/// The loop owns no thread and never waits. A host drives it: it calls
/// ``runNextTask()`` while there is work, tells it about rendering
/// opportunities, and sleeps until ``nextTimerDeadline`` or until something
/// queues a task.
public struct WindowEventLoop<Engine: ScriptEngine & ~Copyable>: ~Copyable {
  /// The script engine, which the loop calls to run callbacks and jobs.
  public var engine: Engine

  /// The loop's queues, documents, timers, and animation frame callbacks.
  public var context: EventLoopContext<Engine>

  /// What "update the rendering" calls into.
  public var renderingSteps: RenderingSteps<Engine>

  public init(
    engine: consuming Engine,
    clock: any EventLoopClock,
    renderingSteps: RenderingSteps<Engine> = RenderingSteps()
  ) {
    self.engine = engine
    context = EventLoopContext(clock: clock)
    self.renderingSteps = renderingSteps
  }

  /// One run through the processing model's steps 1, 2, and 5
  /// (https://html.spec.whatwg.org/multipage/webappapis.html#event-loop-processing-model):
  /// take the oldest runnable task, perform its steps, and perform a
  /// microtask checkpoint. Returns false, and does nothing else, if no task
  /// was runnable.
  ///
  /// First, timeouts due by now complete, which queues their tasks: the
  /// standard waits for them in parallel, and this is where the loop catches
  /// up with that waiting. So do spinning tasks whose goals are met. While a
  /// task is paused, this only checks whether the pause is over.
  ///
  /// Step 4 (reporting long tasks and recording task timing) and step 5's
  /// idle periods for `requestIdleCallback` are not modelled.
  @discardableResult
  public mutating func runNextTask() -> Bool {
    context.completeDueTimeouts()
    if context.isPaused {
      // No task runs while paused; ending the pause finishes the paused task.
      return !resumePausedTask()
    }
    resumeSpinningTasks()
    let documents = context.documents
    let task = context.taskQueues.removeOldestRunnableTask { document in
      guard let document else { return true }
      return documents[document]?.isFullyActive ?? false
    }
    guard let task else { return false }
    context.currentlyRunningTask = RunningTask(
      source: task.source,
      document: task.document,
      timerNestingLevel: task.timerNestingLevel
    )
    task.steps(&self)
    context.currentlyRunningTask = nil
    performMicrotaskCheckpoint()
    return true
  }

  /// Invoke `callback` with `arguments` and "report"
  /// (https://webidl.spec.whatwg.org/#invoke-a-callback-function): prepare to
  /// run script, call it, clean up after running script (which performs a
  /// microtask checkpoint if no other script is running), and then report
  /// what it threw.
  public mutating func invoke(_ callback: Engine.Callback, arguments: CallbackArguments = .none) {
    runScript { engine, context throws(Engine.Exception) in
      try engine.invoke(callback, arguments: arguments, context: &context)
    }
  }

  /// Runs `body` as script: with an entry on the JavaScript execution context
  /// stack, then cleaning up after running script, then reporting what it
  /// threw.
  mutating func runScript(
    _ body: (inout Engine, inout EventLoopContext<Engine>) throws(Engine.Exception) -> Void
  ) {
    context.scriptDepth += 1
    var thrown: Engine.Exception?
    do {
      try body(&engine, &context)
    } catch {
      thrown = error
    }
    cleanUpAfterRunningScript()
    if let thrown {
      report(thrown)
    }
  }

  /// Report an exception
  /// (https://html.spec.whatwg.org/multipage/webappapis.html#report-an-exception).
  /// It may fire an `error` event, which runs script.
  mutating func report(_ exception: Engine.Exception) {
    context.scriptDepth += 1
    engine.report(exception, context: &context)
    cleanUpAfterRunningScript()
  }

  /// Step 3 of "clean up after running script"
  /// (https://html.spec.whatwg.org/multipage/webappapis.html#clean-up-after-running-script).
  private mutating func cleanUpAfterRunningScript() {
    context.scriptDepth -= 1
    if context.scriptDepth == 0 {
      performMicrotaskCheckpoint()
    }
  }
}
