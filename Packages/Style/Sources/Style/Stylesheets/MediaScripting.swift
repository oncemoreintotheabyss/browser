/// Whether scripts run in the document: the `scripting` media feature's
/// value.
///
/// https://drafts.csswg.org/mediaqueries-5/#scripting
public enum MediaScripting: String, Sendable, Hashable, CaseIterable {
  /// Scripts never run.
  case none
  /// Scripts run while the page loads, but not after.
  case initialOnly = "initial-only"
  /// Scripts run, and go on running.
  case enabled
}
