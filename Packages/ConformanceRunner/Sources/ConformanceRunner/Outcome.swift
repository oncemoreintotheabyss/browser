/// How one test case ended. Every case ends in exactly one of these.
public enum Outcome: Equatable, Sendable {
  /// The runner or the engine crashed or threw, the upstream file is missing, or the case
  /// finished without reaching an assertion. Never a pass: a case that checks nothing is an
  /// error, so a run of zero checks cannot count as passing.
  case error(String)
  /// An expectation and the actual value differ.
  case fail(expected: String, actual: String)
  /// The expectations held.
  case pass
  /// Not run, and why.
  case skip(SkipReason)

  /// Pass when the two values are equal, otherwise a failure that shows both.
  public static func comparing<Value: Equatable>(expected: Value, actual: Value) -> Outcome {
    expected == actual
      ? .pass : .fail(expected: String(describing: expected), actual: String(describing: actual))
  }

  /// Whether the case ran: everything but a skip. Run cases are the report's total.
  public var isRun: Bool {
    if case .skip = self { return false }
    return true
  }

  /// Whether the case ran and did not pass: what an expected-failure list names.
  public var isFailure: Bool { isRun && self != .pass }
}

extension Outcome: CustomStringConvertible {
  public var description: String {
    switch self {
    case .error(let message): "error: \(message)"
    case .fail(let expected, let actual): "expected \(expected), got \(actual)"
    case .pass: "pass"
    case .skip(let reason): "skipped: \(reason)"
    }
  }
}
