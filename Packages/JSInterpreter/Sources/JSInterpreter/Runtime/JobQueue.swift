import JSHeap

/// A job the engine queued with HostEnqueuePromiseJob: a promise reaction,
/// or the adoption of a thenable. A handle that keeps the job's values alive
/// until `runJob(_:)` runs it.
///
/// ECMA-262 section 9.5.5: <https://tc39.es/ecma262/#sec-hostenqueuepromisejob>
public struct PromiseJob: Hashable, Sendable {
  let root: PersistentRoot
}

/// The job queue. The runtime queues promise jobs in order; the host runs
/// them when its event loop says to (a microtask checkpoint), either all at
/// once with `runPendingJobs()` or by taking them with `takePendingJobs()`
/// to run among its own microtasks, one `runJob(_:)` each.
extension JSRuntime {
  /// Whether jobs are queued that the host has neither run nor taken.
  public var hasPendingJobs: Bool { !pendingJobs.isEmpty }

  /// Hands every queued job to the host, oldest first. The host must run
  /// each one with `runJob(_:)`, in order.
  public mutating func takePendingJobs() -> [PromiseJob] {
    defer { pendingJobs = [] }
    return pendingJobs
  }

  /// Runs a job and lets go of it. A job catches what a handler throws, so
  /// it throws only when a promise's own resolve or reject function does
  /// (one a subclass supplied), or when the step limit stops it. Its steps
  /// count with those of the script before it.
  public mutating func runJob(_ job: PromiseJob) throws(JSThrow) {
    defer { heap.releasePersistentRoot(job.root) }
    guard let record = heap.value(of: job.root).object else { return }
    try countStep()
    try runPromiseJob(record)
  }

  /// Runs queued jobs, and the jobs they queue, until none is left: a
  /// microtask checkpoint for a host with no microtasks of its own. What a
  /// job throws is reported through `output`, and the next job runs; only
  /// the step limit stops them. Then ClearKeptObjects.
  public mutating func runPendingJobs() throws(JSThrow) {
    defer { clearKeptObjects() }
    while !pendingJobs.isEmpty {
      let jobs = takePendingJobs()
      for (position, job) in jobs.enumerated() {
        do {
          try runJob(job)
        } catch {
          guard isInterrupted else {
            output("Uncaught in a promise job: \(display(error.value))")
            continue
          }
          for unrun in jobs[(position + 1)...] { heap.releasePersistentRoot(unrun.root) }
          throw error
        }
      }
    }
  }

  /// HostEnqueuePromiseJob ( job, realm ): queues a job record made by
  /// NewPromiseReactionJob or NewPromiseResolveThenableJob.
  mutating func enqueuePromiseJob(_ record: JSObject) {
    pendingJobs.append(PromiseJob(root: heap.makePersistentRoot(.object(record))))
  }
}
