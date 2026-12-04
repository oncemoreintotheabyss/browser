/// The steps of a task or microtask: work done with the whole event loop at
/// hand, so it can invoke callbacks, queue more work, and fire events.
public typealias TaskSteps<Engine: ScriptEngine & ~Copyable> = (inout WindowEventLoop<Engine>) ->
  Void

/// A task (https://html.spec.whatwg.org/multipage/webappapis.html#concept-task).
///
/// Named `EventLoopTask` so it does not hide Swift's `Task`. The standard's
/// script evaluation environment settings object set is not kept: it only
/// feeds long task reporting.
struct EventLoopTask<Engine: ScriptEngine & ~Copyable> {
  let steps: TaskSteps<Engine>
  let source: TaskSource

  /// The document the task belongs to; the task is runnable only while it is
  /// fully active. Nil for a task with no document.
  let document: DocumentID?

  /// The timer nesting level of a task the timer initialization steps made;
  /// nil for every other task.
  let timerNestingLevel: Int?

  /// When the task was queued, across all queues: the selection of a task
  /// queue runs the oldest runnable task first.
  let sequence: UInt64
}
