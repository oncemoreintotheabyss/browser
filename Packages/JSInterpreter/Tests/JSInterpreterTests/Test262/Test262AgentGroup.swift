import Foundation
import JSHeap

/// The agents one test262 run started with `$262.agent.start`, each on a
/// thread of its own, and what passes between them and the main agent: the
/// broadcast of a SharedArrayBuffer's block and the reports.
///
/// Every wait here gives up after `patience`, so a test whose agents never
/// answer fails rather than hanging the run.
final class Test262AgentGroup: @unchecked Sendable {
  /// A SharedArrayBuffer's block and the number sent with it.
  struct Broadcast {
    let block: SharedDataBlock
    let maxByteLength: Int?
    let number: Double?
  }

  /// How long the main agent waits for agents, and agents for a broadcast.
  static let patience: TimeInterval = 20

  private let condition = NSCondition()
  /// How many agents have run their script.
  private var startedCount = 0
  /// How many agents' threads have not ended.
  private var runningCount = 0
  /// How many agents asked for a broadcast and have not taken one.
  private var listenerCount = 0
  private var broadcast: Broadcast?
  private var reports: [String] = []
  /// Since when `getReport` has found nothing, while it keeps finding
  /// nothing.
  private var emptySince: Date?

  /// Whether the test started an agent.
  var hasStarted: Bool {
    condition.withLock { startedCount > 0 || runningCount > 0 }
  }

  /// Runs `source` in a new agent and returns once it has run, or false if
  /// it did not run within `patience`.
  func start(_ source: String) -> Bool {
    let index = condition.withLock {
      runningCount += 1
      return startedCount
    }
    let thread = Thread { [self] in
      Test262AgentThread(group: self).run(source)
    }
    thread.stackSize = 64 << 20
    thread.start()
    let deadline = Date(timeIntervalSinceNow: Self.patience)
    return condition.withLock {
      while startedCount <= index {
        if !condition.wait(until: deadline) { return false }
      }
      return true
    }
  }

  /// An agent ran its script; `isListening` if it asked for a broadcast.
  func agentStarted(isListening: Bool) {
    condition.withLock {
      startedCount += 1
      if isListening { listenerCount += 1 }
      condition.broadcast()
    }
  }

  /// An agent's thread is ending.
  func agentEnded() {
    condition.withLock {
      runningCount -= 1
      condition.broadcast()
    }
  }

  /// Sends `message` to every agent that asked for a broadcast and returns
  /// once each has taken it, or false if one did not within `patience`.
  func send(_ message: Broadcast) -> Bool {
    let deadline = Date(timeIntervalSinceNow: Self.patience)
    return condition.withLock {
      broadcast = message
      condition.broadcast()
      while listenerCount > 0 {
        if !condition.wait(until: deadline) { return false }
      }
      return true
    }
  }

  /// The broadcast, once the main agent sends one, or nil if it does not
  /// within `patience`.
  func receive() -> Broadcast? {
    let deadline = Date(timeIntervalSinceNow: Self.patience)
    return condition.withLock {
      while broadcast == nil {
        if !condition.wait(until: deadline) { return nil }
      }
      listenerCount -= 1
      condition.broadcast()
      return broadcast
    }
  }

  /// Queues an agent's report for the main agent.
  func report(_ message: String) {
    condition.withLock { reports.append(message) }
  }

  /// What `getReport` finds.
  enum Report {
    /// The oldest report not yet taken.
    case message(String)
    /// Nothing yet.
    case none
    /// Nothing, and there will be nothing: every agent has ended, or none
    /// has reported for `patience`.
    case silence(String)
  }

  /// The oldest report not yet taken, if there is one.
  func takeReport() -> Report {
    condition.withLock {
      if !reports.isEmpty {
        emptySince = nil
        return .message(reports.removeFirst())
      }
      if runningCount == 0 { return .silence("no agent is running to report") }
      let since = emptySince ?? Date()
      emptySince = since
      if Date().timeIntervalSince(since) > Self.patience {
        return .silence("no agent reported for \(Int(Self.patience)) seconds")
      }
      return .none
    }
  }
}
