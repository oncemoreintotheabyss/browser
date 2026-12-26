import JSHeap
import Testing

@testable import JSInterpreter

/// The hooks an event loop drives: a rejected promise's reason for its
/// `unhandledrejection` event, and FinalizationRegistry cleanup as jobs
/// the host queues as tasks, whose exceptions it reports.
@Suite struct HostHookTests {
  /// What a rejection tracker kept: the promises it was told were rejected.
  final class RejectedPromises {
    var promises: [PersistentRoot] = []
  }

  @Test func aRejectedPromiseGivesItsReason() {
    var runtime = JSRuntime()
    let rejected = RejectedPromises()
    runtime.promiseRejectionTracker = { runtime, promise, operation in
      if operation == .reject {
        rejected.promises.append(runtime.heap.makePersistentRoot(.object(promise)))
      }
    }
    _ = evaluate("Promise.reject('why')", in: &runtime)
    let promise = rejected.promises.first.flatMap { runtime.heap.value(of: $0).object }
    let reason = promise.flatMap { runtime.rejectionReason(of: $0) }
    #expect(reason.map { runtime.display($0) } == "why")
    let fulfilled = try? runtime.evaluateScript("Promise.resolve(1)")
    #expect(fulfilled?.object.flatMap { runtime.rejectionReason(of: $0) } == nil)
  }

  /// A runtime whose registry `registry` has lost the targets of `held`.
  func runtimeWithDeadTargets(_ held: [String]) -> JSRuntime {
    var runtime = JSRuntime()
    let registrations = held.map { "registry.register({}, '\($0)')" }.joined(separator: "; ")
    let setup = """
      globalThis.log = []
      globalThis.registry = new FinalizationRegistry(held => {
        log.push(held); if (held.startsWith('throw')) throw held
      })
      \(registrations)
      """
    _ = evaluate(setup, in: &runtime)
    runtime.heap.collectGarbage()
    return runtime
  }

  @Test func cleanupIsAJobTheHostRuns() throws {
    var runtime = runtimeWithDeadTargets(["a", "b"])
    let pendingBefore = runtime.hasPendingFinalizationCleanup
    #expect(pendingBefore)
    let jobs = runtime.takeFinalizationCleanupJobs()
    #expect(jobs.count == 1)
    #expect(evaluate("log.join()", in: &runtime) == "")
    for job in jobs { try runtime.runFinalizationCleanup(job) }
    #expect(evaluate("log.join()", in: &runtime) == "a,b")
    let pendingAfter = runtime.hasPendingFinalizationCleanup
    #expect(!pendingAfter)
  }

  @Test func aThrowingCallbackStopsTheJobAndLeavesTheRest() {
    var runtime = runtimeWithDeadTargets(["throw-first", "second"])
    let jobs = runtime.takeFinalizationCleanupJobs()
    var thrown: [String] = []
    for job in jobs {
      do {
        try runtime.runFinalizationCleanup(job)
      } catch {
        thrown.append(runtime.display(error.value))
      }
    }
    #expect(thrown == ["throw-first"])
    #expect(evaluate("log.join()", in: &runtime) == "throw-first")
    let pending = runtime.hasPendingFinalizationCleanup
    #expect(pending)
    runtime.runFinalizationCleanup()
    #expect(evaluate("log.join()", in: &runtime) == "throw-first,second")
  }
}
