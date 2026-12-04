/// The unique internal value "run steps after a timeout" returns, naming one
/// wait (https://html.spec.whatwg.org/multipage/timers-and-user-prompts.html#run-steps-after-a-timeout).
public struct TimeoutKey: Hashable, Sendable {
  let number: UInt64
}

/// Steps run when a timeout completes. They run "in parallel" in the
/// standard's terms, so all they may do is queue tasks.
public typealias TimeoutCompletionSteps<Engine: ScriptEngine & ~Copyable> =
  (inout EventLoopContext<Engine>) -> Void

/// One invocation of "run steps after a timeout" that has not completed.
struct PendingTimeout<Engine: ScriptEngine & ~Copyable> {
  let key: TimeoutKey
  let document: DocumentID

  /// When the timeout completes, as the total time its document has been
  /// fully active.
  let dueActiveTime: Duration

  let completionSteps: TimeoutCompletionSteps<Engine>
}
