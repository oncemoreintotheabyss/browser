import Fetch
import JSParser

/// What the engine gives `Fetcher` for opaque-response blocking's last step: whether a
/// "no-cors" body parses as a JavaScript script, by JSParser. It reads the whole body, so a
/// large unlabeled resource is parsed once more.
///
/// https://github.com/annevk/orb
struct JSParserSyntaxCheck: JavaScriptSyntaxChecking {
  func parsesAsScript(_ source: String) -> Bool {
    (try? JSParser(source: source, sourceType: .script).parse()) != nil
  }
}
