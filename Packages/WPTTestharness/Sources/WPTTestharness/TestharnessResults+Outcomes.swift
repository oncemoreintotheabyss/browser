import ConformanceRunner

extension TestharnessResults {
  /// The ID of the case that stands for the harness itself, present when the harness did
  /// not complete with OK.
  public static let harnessCaseID = "(harness)"

  /// One ConformanceRunner case per subtest, by its name, and one more, ``harnessCaseID``,
  /// when the harness errored, timed out, or never completed, or a script threw an
  /// exception it did not catch (which a browser reports to the harness as an error): such
  /// a page is broken even where its subtests passed, and one that registered no subtest
  /// has nothing else to fail.
  ///
  /// A subtest that fails is a failure with its message; one that timed out or did not run
  /// is an error; one whose precondition failed is skipped, as web-platform-tests treats an
  /// optional feature a browser lacks.
  public var caseResults: [CaseResult] {
    var results = subtests.map { CaseResult(id: $0.name, outcome: Self.outcome(of: $0)) }
    if let harness = harnessOutcome {
      results.append(CaseResult(id: Self.harnessCaseID, outcome: harness))
    }
    return results
  }

  private var harnessOutcome: Outcome? {
    let errors = scriptErrors.map(\.message).joined(separator: "; ")
    switch harnessStatus {
    case nil:
      return .error("the harness never completed" + (errors.isEmpty ? "" : ": \(errors)"))
    case .completed:
      return errors.isEmpty ? nil : .error("uncaught exception: \(errors)")
    case .error:
      return .error("harness error: \(harnessMessage ?? errors)")
    case .timeout:
      return .error("harness timed out")
    case .preconditionFailed:
      return .skip(.other("precondition failed: \(harnessMessage ?? "")"))
    }
  }

  private static func outcome(of subtest: Subtest) -> Outcome {
    switch subtest.status {
    case .pass: .pass
    case .fail: .fail(expected: "PASS", actual: subtest.message ?? "FAIL")
    case .timeout: .error("TIMEOUT")
    case .notRun: .error("NOTRUN")
    case .preconditionFailed: .skip(.other("precondition failed: \(subtest.message ?? "")"))
    }
  }
}
