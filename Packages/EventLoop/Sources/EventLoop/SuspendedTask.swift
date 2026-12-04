/// A condition a task waits for while the event loop is spun or paused.
public typealias EventLoopGoal<Engine: ScriptEngine & ~Copyable> =
  (borrowing WindowEventLoop<Engine>) -> Bool

/// A task stopped by "spin the event loop" or "pause" until its goal is met,
/// with the steps that come after.
struct SuspendedTask<Engine: ScriptEngine & ~Copyable> {
  let goal: EventLoopGoal<Engine>
  let continuation: TaskSteps<Engine>

  /// The task that was running: its source is where the continuation is
  /// queued after a spin, and it is running again when a pause ends.
  let task: RunningTask

  /// The JavaScript execution context stack's depth when it was saved.
  let scriptDepth: Int
}
