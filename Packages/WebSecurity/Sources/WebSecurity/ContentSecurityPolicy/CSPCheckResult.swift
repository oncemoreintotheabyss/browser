/// The outcome of a Content Security Policy check: whether it blocked, and the violations to
/// report. A report-only policy adds violations without blocking.
public struct CSPCheckResult: Sendable, Hashable {
  public var isBlocked: Bool
  public var violations: [CSPViolation]

  public init(isBlocked: Bool = false, violations: [CSPViolation] = []) {
    self.isBlocked = isBlocked
    self.violations = violations
  }

  public static let allowed = CSPCheckResult()

  /// Records a violation, and blocks when its policy is enforced.
  mutating func add(_ violation: CSPViolation) {
    violations.append(violation)
    if violation.disposition == .enforce { isBlocked = true }
  }
}
