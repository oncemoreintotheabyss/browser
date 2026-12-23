import Foundation

/// A Shared Data Block: a SharedArrayBuffer's bytes, outside every heap, so
/// that each agent's SharedArrayBuffer over it reads and writes the same
/// memory. Every access holds the block's lock, so agents on other threads
/// see each other's writes and an access inside one critical section is
/// atomic. The block also keeps the waiter lists of `Atomics.wait` and
/// `Atomics.notify` for its locations, under the same lock.
///
/// ECMA-262 section 6.2.9: <https://tc39.es/ecma262/#sec-data-blocks>
/// and section 25.4.3.5: <https://tc39.es/ecma262/#sec-waiterlist-records>
public final class SharedDataBlock: @unchecked Sendable {
  /// Guards `storage` and `waiters`, and wakes waiters.
  private let condition = NSCondition()
  /// The bytes. Read and written only while `condition` is locked.
  var storage: [UInt8]
  /// Every waiter on every location of the block, oldest first. Read and
  /// written only while `condition` is locked.
  fileprivate var waiters: [SharedWaiter] = []

  /// A block of `byteLength` zero bytes.
  public init(byteLength: Int) {
    storage = [UInt8](repeating: 0, count: byteLength)
  }

  /// Runs `body` in the block's critical section (EnterCriticalSection and
  /// LeaveCriticalSection) and returns what it returns.
  ///
  /// ECMA-262 section 25.4.3.10: <https://tc39.es/ecma262/#sec-entercriticalsection>
  public func withCriticalSection<Result, Failure: Error>(
    _ body: (CriticalSection) throws(Failure) -> Result
  ) throws(Failure) -> Result {
    enterCriticalSection()
    defer { leaveCriticalSection() }
    return try body(CriticalSection(block: self))
  }

  /// EnterCriticalSection, for an accessor that cannot take a closure.
  func enterCriticalSection() {
    condition.lock()
  }

  /// LeaveCriticalSection.
  func leaveCriticalSection() {
    condition.unlock()
  }

  /// What a critical section may touch: the bytes and the waiters, and
  /// waiting for a notification.
  public struct CriticalSection {
    fileprivate let block: SharedDataBlock

    /// The block's bytes.
    public var bytes: [UInt8] {
      get { block.storage }
      nonmutating _modify { yield &block.storage }
    }

    /// The waiters on every location of the block, oldest first.
    public var waiters: [SharedWaiter] {
      get { block.waiters }
      nonmutating _modify { yield &block.waiters }
    }

    /// Suspends the agent until `waiter` is notified or `deadline` passes
    /// (never, for nil), leaving the critical section meanwhile. Returns
    /// whether it was notified; if it was not, `waiter` leaves the list.
    ///
    /// ECMA-262 section 25.4.3.13: <https://tc39.es/ecma262/#sec-suspendthisagent>
    public func wait(for waiter: SharedWaiter, until deadline: Date?) -> Bool {
      while !waiter.isNotified {
        if let deadline {
          if !block.condition.wait(until: deadline) { break }
        } else {
          block.condition.wait()
        }
      }
      if !waiter.isNotified { block.waiters.removeAll { $0 === waiter } }
      return waiter.isNotified
    }

    /// Wakes every suspended agent to look at its waiter again: what
    /// NotifyWaiter does after marking the ones it notifies.
    ///
    /// ECMA-262 section 25.4.3.15: <https://tc39.es/ecma262/#sec-notifywaiter>
    public func wakeWaiters() {
      block.condition.broadcast()
    }
  }
}

/// A Waiter Record in a block's waiter list: the byte index it waits on,
/// whether `Atomics.notify` has notified it, and, for an `Atomics.waitAsync`
/// waiter, what tells its agent. `isNotified` is read and written only in
/// the block's critical section.
///
/// ECMA-262 section 25.4.3.5: <https://tc39.es/ecma262/#sec-waiterlist-records>
public final class SharedWaiter: @unchecked Sendable {
  /// The byte index in the block of the location waited on.
  public let byteIndex: Int
  /// Whether a notify took this waiter from its list.
  public var isNotified = false
  /// For an async waiter, called in the critical section when it is
  /// notified, to queue the job that settles its promise in its agent.
  public let wake: (@Sendable () -> Void)?

  public init(byteIndex: Int, wake: (@Sendable () -> Void)? = nil) {
    self.byteIndex = byteIndex
    self.wake = wake
  }
}
