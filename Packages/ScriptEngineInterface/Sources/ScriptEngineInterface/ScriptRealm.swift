/// One global environment that scripts run in: the realm of a document's `Window`.
///
/// https://tc39.es/ecma262/#sec-code-realms
@MainActor
public protocol ScriptRealm: AnyObject {
  /// Runs a classic script, as "run a classic script" does with "rethrow errors" false: the
  /// script runs to its end or to an uncaught exception, which comes back as a
  /// ``ScriptError`` for the caller to report.
  ///
  /// https://html.spec.whatwg.org/multipage/webappapis.html#run-a-classic-script
  func runClassicScript(_ script: ScriptSource) throws(ScriptError)
}
