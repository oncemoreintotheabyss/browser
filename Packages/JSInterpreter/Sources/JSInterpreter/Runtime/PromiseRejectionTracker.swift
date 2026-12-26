import JSHeap

/// What HostPromiseRejectionTracker is told about a promise.
///
/// ECMA-262 section 27.2.1.9: <https://tc39.es/ecma262/#sec-host-promise-rejection-tracker>
public enum PromiseRejectionOperation: Sendable {
  /// The promise was rejected with no handler.
  case reject
  /// A handler was added to a promise rejected with none.
  case handle
}

/// The host's HostPromiseRejectionTracker: called with the promise and the
/// operation, for the HTML standard's unhandled rejection events. It runs
/// in the middle of rejecting or `then`, so it must not run script. The
/// promise is alive only during the call; keep a persistent root to hold it.
public typealias PromiseRejectionTracker =
  (inout JSRuntime, JSObject, PromiseRejectionOperation) -> Void

extension JSRuntime {
  /// HostPromiseRejectionTracker ( promise, operation ), when the promise
  /// has no handler yet.
  mutating func trackRejection(_ promise: JSObject, _ operation: PromiseRejectionOperation) {
    guard let tracker = promiseRejectionTracker,
      heap.internalSlots(of: promise)?.values[PromiseSlot.isHandled].boolean == false
    else { return }
    tracker(&self, promise, operation)
  }

  /// A rejected promise's [[PromiseResult]], the `reason` of a
  /// PromiseRejectionEvent; nil for anything but a rejected promise.
  public func rejectionReason(of promise: JSObject) -> JSValue? {
    guard let slots = heap.internalSlots(of: promise),
      slots.kind == InternalSlotKind.promise.rawValue,
      slots.values[PromiseSlot.state].number == PromiseState.rejected.rawValue
    else { return nil }
    return slots.values[PromiseSlot.result]
  }
}
