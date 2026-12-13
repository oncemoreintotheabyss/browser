/// Why a case was not run. The report shows these as "not run yet, because…".
public enum SkipReason: Hashable, Sendable, CustomStringConvertible {
  /// The case needs something not built yet, named in prose: `needsFeature("the DOM")`.
  case needsFeature(String)
  /// The case needs a page's scripts to run.
  case needsScripting
  /// The case needs web-platform-tests' server, which is not running.
  case needsTestServer
  /// Any other reason, in prose.
  case other(String)

  public var description: String {
    switch self {
    case .needsFeature(let feature): "needs \(feature)"
    case .needsScripting: "needs scripting"
    case .needsTestServer: "needs a test server"
    case .other(let reason): reason
    }
  }

  /// Whether the reason says something. A skip without one is a warning locally and a problem
  /// in CI.
  public var isGiven: Bool {
    switch self {
    case .needsFeature(let text), .other(let text):
      !text.allSatisfy(\.isWhitespace)
    case .needsScripting, .needsTestServer:
      true
    }
  }
}
