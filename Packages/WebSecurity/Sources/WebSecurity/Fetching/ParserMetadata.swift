/// Whether the element that started a request was inserted by the HTML parser.
///
/// https://fetch.spec.whatwg.org/#concept-request-parser-metadata
public enum ParserMetadata: String, Sendable, Hashable {
  case none = ""
  case parserInserted = "parser-inserted"
  case notParserInserted = "not-parser-inserted"
}
