import Foundation
import ScriptEngineInterface

/// One answer handed from a task to a thread that waits for it: what a synchronous
/// `XMLHttpRequest` blocks on while `WPTPageFetcher` fetches off the main actor.
final class SynchronousAnswer: @unchecked Sendable {
  private let given = DispatchSemaphore(value: 0)
  private var answer: ResourceResponse?

  /// Gives the answer, once, and wakes the waiting thread.
  func give(_ answer: ResourceResponse?) {
    self.answer = answer
    given.signal()
  }

  /// Waits for the answer, for at most `timeout`: nil, a network error, when none came by
  /// then. The main thread waits here, so an answer that never comes would otherwise stall
  /// every page run in the process (#2439).
  func wait(timeout: DispatchTimeInterval) -> ResourceResponse? {
    guard given.wait(timeout: .now() + timeout) == .success else { return nil }
    return answer
  }
}
