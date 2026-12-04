/// A microtask: a task made by "queue a microtask"
/// (https://html.spec.whatwg.org/multipage/webappapis.html#queue-a-microtask).
public enum Microtask<Engine: ScriptEngine & ~Copyable> {
  /// Invoke a callback with no arguments and report what it throws, as
  /// `queueMicrotask(callback)` does
  /// (https://html.spec.whatwg.org/multipage/timers-and-user-prompts.html#dom-queuemicrotask).
  case callback(Engine.Callback)

  /// Run a job the engine made, as HostEnqueuePromiseJob does
  /// (https://html.spec.whatwg.org/multipage/webappapis.html#hostenqueuepromisejob).
  case job(Engine.Job)

  /// Any other specification's steps, such as notifying mutation observers
  /// or the synchronous section of an algorithm awaiting a stable state.
  case steps(TaskSteps<Engine>)
}
