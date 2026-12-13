import ConformanceRunner
import ScriptEngineInterface

/// What a testharness.js page reported: the harness's status and each subtest's, as its
/// completion callback gives them, and the exceptions the page's scripts did not catch.
///
/// https://web-platform-tests.org/writing-tests/testharness-api.html#harness-status
public struct TestharnessResults: Equatable, Sendable {
  /// The harness's status, or nil when the harness never completed.
  public var harnessStatus: HarnessStatus?

  /// Why the harness did not complete with OK, as it says.
  public var harnessMessage: String?

  /// Every subtest the page registered, in order.
  public var subtests: [Subtest]

  /// Exceptions the page's scripts threw and did not catch.
  public var scriptErrors: [ScriptError]

  public init(
    harnessStatus: HarnessStatus?, harnessMessage: String? = nil, subtests: [Subtest],
    scriptErrors: [ScriptError] = []
  ) {
    self.harnessStatus = harnessStatus
    self.harnessMessage = harnessMessage
    self.subtests = subtests
    self.scriptErrors = scriptErrors
  }

  /// testharness.js's harness statuses. `completed` is the harness's `OK`.
  public enum HarnessStatus: Int, Sendable {
    case completed = 0
    case error = 1
    case timeout = 2
    case preconditionFailed = 3
  }

  /// One subtest: its name, status, and the message of a failure.
  public struct Subtest: Equatable, Sendable {
    public var name: String
    public var status: SubtestStatus
    public var message: String?

    public init(name: String, status: SubtestStatus, message: String? = nil) {
      self.name = name
      self.status = status
      self.message = message
    }
  }

  /// testharness.js's subtest statuses.
  public enum SubtestStatus: Int, Sendable {
    case pass = 0
    case fail = 1
    case timeout = 2
    case notRun = 3
    case preconditionFailed = 4
  }
}
