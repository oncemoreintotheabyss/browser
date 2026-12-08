/// How a web-platform-tests file reports its results.
public enum WPTTestKind: Equatable, Sendable {
  /// A testharness.js test: a page or script that registers subtests.
  case testharness

  /// A reftest: a page compared with the page its `<link rel="match">` or `"mismatch"` names.
  /// It is one test.
  case reftest

  /// Anything else that is a test, such as a crash test: one test.
  case other
}
