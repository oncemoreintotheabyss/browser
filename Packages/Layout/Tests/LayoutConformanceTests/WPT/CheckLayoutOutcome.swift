/// What running a check-layout page comes to.
enum CheckLayoutOutcome: Equatable {
  /// Why a page is not run: it needs scripting, which the runner does not do.
  enum Reason: Equatable {
    /// The markup has no `data-expected-*` or `data-offset-*` attribute: the script adds them,
    /// or the elements that carry them.
    case noChecks
    /// A script does more than call `checkLayout`, so the layout it checks is not the markup's.
    case scripted
  }

  /// Not run yet; it counts as one test not run.
  case notRunYet(Reason)
  /// Run: the mismatches, as `element attribute: expected, got`, none when every check holds.
  case checked(mismatches: [String])
}
