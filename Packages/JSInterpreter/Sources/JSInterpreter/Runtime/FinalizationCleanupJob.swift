import JSHeap

/// A FinalizationRegistry with held values whose targets died: the job
/// HostEnqueueFinalizationRegistryCleanupJob queues. A handle that keeps the
/// registry alive until `runFinalizationCleanup(_:)` runs it.
///
/// ECMA-262 section 9.13: <https://tc39.es/ecma262/#sec-host-cleanup-finalization-registry>
public struct FinalizationCleanupJob: Hashable, Sendable {
  let root: PersistentRoot
}

/// FinalizationRegistry cleanup for a host with an event loop, which queues
/// each job as a task (HTML queues it on the registry's global's JavaScript
/// engine task source) and reports what it throws.
extension JSRuntime {
  /// Whether a collection found targets dead whose registries' callbacks
  /// have not been called.
  public var hasPendingFinalizationCleanup: Bool {
    finalizationRegistries.contains { reference in
      guard let registry = heap.target(of: reference)?.object else { return false }
      return !(heap.internalSlots(of: registry)?.finalized.isEmpty ?? true)
    }
  }

  /// One job for each registry with held values to clean up, in the order
  /// the registries were made. The host must run each with
  /// `runFinalizationCleanup(_:)`.
  public mutating func takeFinalizationCleanupJobs() -> [FinalizationCleanupJob] {
    var jobs: [FinalizationCleanupJob] = []
    for reference in finalizationRegistries {
      guard let registry = heap.target(of: reference)?.object,
        !(heap.internalSlots(of: registry)?.finalized.isEmpty ?? true)
      else { continue }
      jobs.append(FinalizationCleanupJob(root: heap.makePersistentRoot(.object(registry))))
    }
    return jobs
  }

  /// CleanupFinalizationRegistry: calls the registry's cleanup callback once
  /// for each held value, and lets go of the job. A callback that throws
  /// stops it, and the held values not yet passed wait for the next job.
  ///
  /// ECMA-262 section 26.2.1.2: <https://tc39.es/ecma262/#sec-cleanup-finalization-registry>
  public mutating func runFinalizationCleanup(_ job: FinalizationCleanupJob) throws(JSThrow) {
    defer { heap.releasePersistentRoot(job.root) }
    guard let registry = heap.value(of: job.root).object else { return }
    try cleanUpFinalizationRegistry(registry)
  }

  /// Passes the registry's held values to its callback one at a time, each
  /// taken out of the registry before its call.
  mutating func cleanUpFinalizationRegistry(_ registry: JSObject) throws(JSThrow) {
    while let slots = heap.internalSlots(of: registry), let heldValue = slots.finalized.first {
      let scope = heap.openRootScope()
      defer { heap.closeRootScope(scope) }
      _ = heap.root(heldValue)
      _ = heap.withInternalSlots(of: registry) { $0.finalized.removeFirst() }
      _ = try callFunction(slots.values[0], this: .undefined, arguments: [heldValue])
    }
  }
}
