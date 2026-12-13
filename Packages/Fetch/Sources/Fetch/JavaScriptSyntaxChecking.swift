/// Whether a text parses as a JavaScript script, which opaque-response blocking asks of a
/// "no-cors" response it could not decide by its MIME type or its first bytes. Fetch has no
/// JavaScript parser of its own; the engine gives `Fetcher` one.
///
/// https://github.com/annevk/orb
public protocol JavaScriptSyntaxChecking: Sendable {
  /// Whether `source` parses as a Script (not a Module), early errors included.
  func parsesAsScript(_ source: String) -> Bool
}
