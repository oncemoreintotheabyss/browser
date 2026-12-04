extension WindowEventLoop where Engine: ~Copyable {
  /// Spin the event loop until `goal` is met, then perform `continuation`
  /// (https://html.spec.whatwg.org/multipage/webappapis.html#spin-the-event-loop).
  ///
  /// A Swift function cannot be stopped halfway and resumed, so the steps
  /// after the spin are `continuation`, and the caller must return as soon as
  /// this returns: that is step 7, "stop task". Other tasks run meanwhile.
  /// When the goal is met, the continuation is queued as a task on the
  /// spinning task's source, with the saved JavaScript execution context
  /// stack back in place.
  public mutating func spin(
    until goal: @escaping EventLoopGoal<Engine>,
    then continuation: @escaping TaskSteps<Engine>
  ) {
    // Steps 1 and 2. Spinning outside any task is spinning in a task of the
    // DOM manipulation task source.
    let task =
      context.currentlyRunningTask
      ?? RunningTask(source: .domManipulation, document: nil, timerNestingLevel: nil)
    // Steps 3 and 4.
    let oldStack = context.scriptDepth
    context.scriptDepth = 0
    // Step 5: does nothing if the spinning task is a microtask.
    performMicrotaskCheckpoint()
    // Step 6.
    context.spinningTasks.append(
      SuspendedTask(goal: goal, continuation: continuation, task: task, scriptDepth: oldStack)
    )
    // The caller unwinds from here, through whatever pushed the old stack.
    context.scriptDepth = oldStack
  }

  /// Step 6.2 of "spin the event loop" for every spinning task whose goal is
  /// met: queue a task on its source to put back the old stack and go on.
  mutating func resumeSpinningTasks() {
    guard !context.spinningTasks.isEmpty else { return }
    var waiting: [SuspendedTask<Engine>] = []
    for spinning in context.spinningTasks {
      guard spinning.goal(self) else {
        waiting.append(spinning)
        continue
      }
      context.queueTask(on: spinning.task.source, document: spinning.task.document) { loop in
        let depth = loop.context.scriptDepth
        loop.context.scriptDepth = spinning.scriptDepth
        spinning.continuation(&loop)
        loop.context.scriptDepth = depth
      }
    }
    context.spinningTasks = waiting
  }

  /// Pause until `goal` is met, then perform `continuation`
  /// (https://html.spec.whatwg.org/multipage/webappapis.html#pause).
  ///
  /// Unlike spinning, no other task runs while paused: ``runNextTask()``
  /// only checks the goal, and when it is met performs the continuation as
  /// the rest of the paused task, followed by the microtask checkpoint that
  /// ends a task. As with ``spin(until:then:)``, the caller returns as soon
  /// as this returns. Script cannot block in the middle of a call here, so
  /// pausing from inside script (`alert()`) is the engine's to model.
  public mutating func pause(
    until goal: @escaping EventLoopGoal<Engine>,
    then continuation: @escaping TaskSteps<Engine>
  ) {
    precondition(context.pausedTask == nil, "only one task can be paused")
    let task =
      context.currentlyRunningTask
      ?? RunningTask(source: .domManipulation, document: nil, timerNestingLevel: nil)
    // Step 3: show the current state before waiting.
    let steps = renderingSteps
    for document in context.documentsInOrder where context.isFullyActive(document) {
      steps.updateTheRenderingOrUserInterface(document, &self)
    }
    // Step 4.
    context.pausedTask = SuspendedTask(
      goal: goal,
      continuation: continuation,
      task: task,
      scriptDepth: context.scriptDepth
    )
  }

  /// Ends the pause if its goal is met, finishing the paused task. Returns
  /// whether the loop is still paused.
  mutating func resumePausedTask() -> Bool {
    guard let paused = context.pausedTask else { return false }
    guard paused.goal(self) else { return true }
    context.pausedTask = nil
    let outerTask = context.currentlyRunningTask
    context.currentlyRunningTask = paused.task
    context.scriptDepth = paused.scriptDepth
    paused.continuation(&self)
    context.scriptDepth = 0
    context.currentlyRunningTask = outerTask
    performMicrotaskCheckpoint()
    return false
  }
}
