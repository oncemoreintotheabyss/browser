/// An event loop's task queues: one per task source
/// (https://html.spec.whatwg.org/multipage/webappapis.html#task-queue).
///
/// A task queue is a set, not a queue: the processing model takes the first
/// runnable task, which need not be the first task.
struct TaskQueues<Engine: ScriptEngine & ~Copyable> {
  private var queues: [TaskSource: [EventLoopTask<Engine>]] = [:]
  private var nextSequence: UInt64 = 0

  var isEmpty: Bool { queues.values.allSatisfy(\.isEmpty) }

  /// Steps 8 and 9 of "queue a task": append the task to its source's queue.
  mutating func append(
    source: TaskSource,
    document: DocumentID?,
    timerNestingLevel: Int? = nil,
    steps: @escaping TaskSteps<Engine>
  ) {
    let task = EventLoopTask(
      steps: steps,
      source: source,
      document: document,
      timerNestingLevel: timerNestingLevel,
      sequence: nextSequence
    )
    nextSequence += 1
    queues[source, default: []].append(task)
  }

  /// Whether any queue has a runnable task.
  func hasRunnableTask(isRunnable: (DocumentID?) -> Bool) -> Bool {
    queues.values.contains { queue in queue.contains { isRunnable($0.document) } }
  }

  /// Steps 2.1 and 2.3 of the processing model: choose a task queue with a
  /// runnable task, and remove its first runnable task.
  ///
  /// The choice is implementation-defined; this takes the queue whose first
  /// runnable task was queued earliest, so tasks run in the order they were
  /// queued unless their document is not fully active.
  mutating func removeOldestRunnableTask(
    isRunnable: (DocumentID?) -> Bool
  ) -> EventLoopTask<Engine>? {
    var oldestSource: TaskSource?
    var oldestIndex = 0
    var oldestSequence = UInt64.max
    for (source, queue) in queues {
      guard let index = queue.firstIndex(where: { isRunnable($0.document) }) else { continue }
      if queue[index].sequence < oldestSequence {
        oldestSource = source
        oldestIndex = index
        oldestSequence = queue[index].sequence
      }
    }
    guard let oldestSource else { return nil }
    return queues[oldestSource]?.remove(at: oldestIndex)
  }

  /// Removes every task whose document is `document`.
  mutating func removeAll(document: DocumentID) {
    for source in queues.keys {
      queues[source]!.removeAll { $0.document == document }
    }
  }
}
