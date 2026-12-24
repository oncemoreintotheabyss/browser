import Fetch
import JSParser

/// What the engine gives `Fetcher` for opaque-response blocking, done here with JSParser.
struct JSParserSyntaxCheck: JavaScriptSyntaxChecking {
  func parsesAsScript(_ source: String) -> Bool {
    (try? JSParser(source: source, sourceType: .script).parse()) != nil
  }
}
